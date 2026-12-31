# Included by contracts_fir. Liveness is separate from the forward journal:
# a use in one branch must not keep the descriptor live in its sibling.
type
  ViewNode = object
    stmt: Cursor
    preds: seq[int]
    defines: SymId
    live: HashSet[SymId]

  ViewReads = object
    holders, blocked: HashSet[SymId]
    parents: Table[SymId, SymId] # a child also keeps its parent alive
    conversions: Table[SymId, int] # hidden openArray temp -> initializer
    bounded: HashSet[int]
    elements: Table[SymId, SymId] # compiler-generated lent/var temp -> view
    safe: HashSet[int] # validated occurrence of a view symbol
    nodes: seq[ViewNode]
    labels: Table[SymId, int]
    pending: seq[tuple[node: int, holder: SymId]]
    incomplete: bool

proc directRoutine(call: Cursor): Cursor =
  if call.exprKind in CallKinds:
    let fn = call.childCursor
    if fn.isSymbol and not pool.symIsLocal(fn.symId):
      let res = tryLoadSym(fn.symId)
      if res.status == LacksNothing and isRoutine(res.decl.symKind): return res.decl
  result = default(Cursor)

const
  ViewScalarTypes = {IntT, UIntT, BoolT, FloatT, CharT}

proc viewOperation(call: Cursor): string =
  let decl = directRoutine(call)
  if cursorIsNil(decl): return ""
  result = systemInstanceName(decl)
  if result.len == 0: result = regionOperation(decl)

proc takesScalar(call, value: Cursor): bool =
  # A lent temporary passed to a var, lent or unknown formal must stay live.
  let decl = directRoutine(call)
  if cursorIsNil(decl): return false
  var params = asRoutine(decl, SkipInclBody).params
  if not params.isParamsTag: return false
  var byRef = firstParamPassedByRef(params)
  params = sub(params)
  var arg = call.childCursor
  skip arg
  while params.hasMore and arg.hasMore:
    let formal = takeLocal(params, SkipFinalParRi)
    if toUniqueId(arg) == toUniqueId(value):
      return not byRef and formal.typ.typeKind in ViewScalarTypes and
        not hasPragma(formal.pragmas, ByrefP)
    skip arg
    byRef = false
  result = false

proc readsScalar(parent, value: Cursor): bool =
  if parent.symKind in {LetY, VarY}:
    let loc = asLocal(parent)
    return loc.typ.typeKind in ViewScalarTypes and not hasPragma(loc.pragmas, ByrefP) and
      toUniqueId(loc.val) == toUniqueId(value)
  result = takesScalar(parent, value)

proc viewOwner(arg: Cursor): Cursor =
  ## SplitRegions keeps one loan for both fields. A use through either
  ## field (or its child) must keep the entire holder alive.
  result = arg
  if result.hasMore and result.exprKind == HaddrX: result = result.childCursor
  while result.hasMore and result.exprKind == DotX: result = result.childCursor

proc viewReceiver(call: Cursor): Cursor =
  var arg = call.childCursor
  skip arg
  result = viewOwner(arg)

proc collectViewLocals(r: var ViewReads; n: Cursor) =
  ## Establish candidates and prove any exceptional uses before the backwards
  ## traversal. Every other occurrence (including captures) disqualifies its
  ## holder. A local rebind is not a new lifetime for the same candidate.
  if not n.isTagLit or isRoutine(n.symKind): return
  if n.symKind in {LetY, VarY}:
    let d = asLocal(n)
    let name = d.name.symId
    if d.val.isSymbol and d.val.symId in r.holders and d.pragmas.isDotToken and
        isArrayView(d.typ):
      r.holders.incl name
      r.parents[name] = d.val.symId
      r.safe.incl toUniqueId(d.val)
    elif d.val.exprKind in CallKinds:
      var source = viewReceiver(d.val)
      # A view through a named pointer is also a local descriptor.
      # The forward pass tracks the storage captured at its creation.
      if source.exprKind in {DerefX, DdotX} and
          viewOperation(d.val) in ["toOpenArray", "toMutOpenArray"]:
        source = source.childCursor
      if source.isSymbol:
        let op = viewOperation(d.val)
        if op == "toOpenArray" and d.val.exprKind == HcallX and hasPragma(d.pragmas, InlineP):
          r.conversions[name] = toUniqueId(d.val)
        if d.pragmas.isDotToken and
            ((op in ["toOpenArray", "toMutOpenArray"] and isArrayView(d.typ)) or
             op in ["borrowMut", "reborrow", "splitAtMut"]):
          r.holders.incl name
          if source.symId in r.holders:
            r.parents[name] = source.symId
            r.safe.incl toUniqueId(source)
        elif op == "[]" and source.symId in r.holders and
            hasPragma(d.pragmas, InlineP) and d.typ.typeKind in {MutT, LentT} and
            d.typ.childCursor.typeKind in ViewScalarTypes:
          r.elements[name] = source.symId
          r.safe.incl toUniqueId(source)
  elif n.exprKind in CallKinds:
    let arg = viewReceiver(n)
    if arg.isSymbol and arg.symId in r.conversions and viewOperation(n) == "toOpenArray":
      # A hidden receiver has one consumer. A slice reads only its own
      # bounds, so perform the check at that call, after both bounds.
      var first = n.childCursor
      skip first
      if first.isSymbol and not cursorIsNil(sliceBounds(first, false).last):
        r.bounded.incl r.conversions.getOrQuit(arg.symId)
    if arg.isSymbol and arg.symId in r.holders and viewOperation(n) in ["len", "[]="]:
      r.safe.incl toUniqueId(arg)
  elif n.finalIrKind == UnknownV:
    # The synthetic invalidation after []= or reborrow is part of the use.
    let owner = viewOwner(n.childCursor)
    if owner.isSymbol: r.safe.incl toUniqueId(owner)
  var it = sub(n)
  while it.hasMore:
    collectViewLocals(r, it)
    skip it

proc addLive(r: var ViewReads; at: int; holder: SymId) =
  if holder notin r.nodes[at].live:
    r.nodes[at].live.incl holder
    r.pending.add (at, holder)

proc recordViewUses(r: var ViewReads; at: int; n, parent, outer: Cursor) =
  if n.isSymbol:
    let s = n.symId
    if s in r.holders:
      if toUniqueId(n) notin r.safe: r.blocked.incl s
      r.addLive(at, s)
    elif s in r.elements:
      let view = r.elements.getOrQuit(s)
      if parent.exprKind != HderefX or
          (outer.exprKind notin BuiltinBinaryOps and not readsScalar(outer, parent)):
        r.blocked.incl view
      r.addLive(at, view)
  elif n.isTagLit and n.finalIrKind != KillV:
    # A jump hidden in an opaque statement (for example a finally body)
    # has no edge in this graph. Retain lexical lifetimes in that case.
    if n.finalIrKind in {JmpV, ContinueV}: r.incomplete = true
    var child = sub(n)
    while child.hasMore:
      recordViewUses(r, at, child, n, parent)
      skip child

proc viewNode(r: var ViewReads; stmt = default(Cursor)): int =
  result = r.nodes.len
  r.nodes.add ViewNode(stmt: stmt, defines: NoSymId)

proc connectRead(r: var ViewReads; src, dest: int) =
  if dest >= 0: r.nodes[dest].preds.add src

proc mayUnwindView(n: Cursor): bool =
  ## Match the forward checks at .raises calls and explicit raises. An
  ## unresolved target, heap allocation or early exit may need cleanup.
  if not n.isTagLit: return false
  if n.stmtKind in {RaiseS, RetS} or n.exprKind == NewobjX: return true
  if n.exprKind in CallKinds:
    let decl = directRoutine(n)
    if cursorIsNil(decl) or hasPragma(asRoutine(decl, SkipInclBody).pragmas, RaisesP):
      return true
  var it = sub(n)
  while it.hasMore:
    if mayUnwindView(it): return true
    skip it
  result = false

proc viewGraph(r: var ViewReads; n: Cursor; next, repeat, unwind: int): int =
  ## Build reverse edges. Forward labels have already been bound because
  ## statements are visited in reverse. The only backwards transfer is a
  ## continue to the innermost loop. -1 is a procedure exit.
  if n.isDotToken: return next
  let at = r.viewNode(n)
  result = at
  if n.stmtKind in {StmtsS, ScopeS, BlockS}:
    var statements: seq[Cursor] = @[]
    var it = sub(n)
    while it.hasMore:
      statements.add it
      skip it
    var target = next
    for i in countdown(statements.high, 0):
      target = r.viewGraph(statements[i], target, repeat, unwind)
    r.connectRead(at, target)
  elif n.finalIrKind == IteV or n.stmtKind == CaseS:
    var arm = sub(n)
    if unwind >= 0 and mayUnwindView(arm): r.connectRead(at, unwind)
    r.recordViewUses(at, arm, n, n)
    skip arm
    var complete = false
    while arm.hasMore:
      var body = arm
      if n.stmtKind == CaseS:
        body = arm.childCursor
        if arm.substructureKind == OfU: skip body
        else: complete = true
      let entry = r.viewGraph(body, next, repeat, unwind)
      r.connectRead(at, entry)
      skip arm
    if n.stmtKind == CaseS and not complete: r.connectRead(at, next)
  elif n.finalIrKind == LoopV or n.stmtKind == ForS:
    var body = sub(n)
    if n.stmtKind == ForS:
      r.connectRead(at, unwind) # resuming or closing the iterator
      r.recordViewUses(at, body, n, n)
      skip body
      skip body # binders
      r.connectRead(at, next) # implicit iterator exhaustion
    let entry = r.viewGraph(body, at, at, unwind)
    r.connectRead(at, entry)
  elif n.finalIrKind == ContinueV:
    r.connectRead(at, unwind)
    if repeat < 0 or not n.childCursor.isDotToken: r.incomplete = true
    r.connectRead(at, repeat)
  elif n.finalIrKind == JmpV:
    r.connectRead(at, unwind)
    let dest = n.childCursor.symId
    if dest notin r.labels: r.incomplete = true
    else: r.connectRead(at, r.labels.getOrQuit(dest))
  elif n.finalIrKind == LabV:
    r.labels[n.childCursor.symId] = at
    r.connectRead(at, next)
  elif n.stmtKind == TryS:
    # A raising statement can transfer to any handler. The finally
    # reads are required on every exit, including return, break and raise.
    # Treat cleanup as one indivisible use because it can resume different
    # pending exits. No shortening inside the cleanup itself.
    let body = n.childCursor
    var clause = body
    skip clause
    var handlers: seq[Cursor] = @[]
    while clause.substructureKind == ExceptU:
      var handler = clause.childCursor
      while handler.hasMore and handler.stmtKind notin {StmtsS, ScopeS}:
        skip handler
      if handler.hasMore: handlers.add handler
      skip clause
    var normal = next
    let escaped = r.viewNode()
    r.connectRead(escaped, unwind)
    if clause.substructureKind == FinU:
      normal = r.viewNode()
      r.recordViewUses(normal, clause, n, n)
      r.connectRead(normal, next)
      r.connectRead(normal, unwind)
      r.connectRead(escaped, normal)
    let dispatch = r.viewNode()
    r.connectRead(dispatch, escaped)
    for handler in handlers:
      let entry = r.viewGraph(handler, normal, repeat, escaped)
      r.connectRead(dispatch, entry)
    let entry = r.viewGraph(body, normal, repeat, dispatch)
    r.connectRead(at, entry)
  else:
    if unwind >= 0 and mayUnwindView(n): r.connectRead(at, unwind)
    if n.symKind in {LetY, VarY}: r.nodes[at].defines = asLocal(n).name.symId
    r.recordViewUses(at, n, n, n)
    if n.stmtKind notin {RaiseS, RetS}: r.connectRead(at, next)

proc planLastViewReads(c: var FirContext; body: Cursor) =
  if body.stmtKind != StmtsS: return
  var r = ViewReads()
  r.collectViewLocals(body)
  c.p.boundedConversions = move r.bounded
  if r.holders.len == 0: return
  discard r.viewGraph(body, -1, -1, -1)
  if r.incomplete: return
  # Each pair (statement, holder) enters the worklist at most once. Walking
  # predecessors computes uses U (liveOut - definitions) to a fixed point,
  # including nested loops and jump targets. Preserve the complete chain
  # of parents even when only a reborrow or a copy is used.
  while r.pending.len > 0:
    let (at, holder) = r.pending.pop()
    if holder in r.parents: r.addLive(at, r.parents.getOrQuit(holder))
    for i in 0 ..< r.nodes[at].preds.len:
      let pred = r.nodes[at].preds[i]
      if r.nodes[pred].defines != holder: r.addLive(pred, holder)
  for holder in r.blocked:
    var parent = holder
    while parent in r.parents:
      parent = r.parents.getOrQuit(parent)
      r.holders.excl parent
    r.holders.excl holder
  if r.holders.len == 0: return
  c.p.readHolders = move r.holders
  for node in r.nodes.mitems:
    if not cursorIsNil(node.stmt):
      c.p.liveViews[toUniqueId(node.stmt)] = move node.live
