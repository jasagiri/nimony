# Included by contracts_fir. Only immutable descriptors initialized directly
# from local sequences qualify. Every occurrence needs a proof that it consumes
# a scalar; copying a descriptor, capturing it or taking its address opts out.
type
  ViewReads = object
    last: Table[SymId, Cursor]
    elements: Table[SymId, SymId] # compiler-generated lent temp -> view
    blocked: HashSet[SymId]
    stmt: Cursor

proc directRoutine(call: Cursor): Cursor =
  if call.exprKind in CallKinds:
    let fn = call.childCursor
    if fn.isSymbol and not pool.symIsLocal(fn.symId):
      let res = tryLoadSym(fn.symId)
      if res.status == LacksNothing and isRoutine(res.decl.symKind): return res.decl
  result = default(Cursor)

proc viewOperation(call: Cursor): string =
  let decl = directRoutine(call)
  if cursorIsNil(decl): return ""
  result = systemInstanceName(decl)

proc takesInteger(call, value: Cursor): bool =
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
      return not byRef and formal.typ.typeKind in {IntT, UIntT} and
        not hasPragma(formal.pragmas, ByrefP)
    skip arg
    byRef = false
  result = false

proc readsInteger(parent, value: Cursor): bool =
  if parent.symKind in {LetY, VarY}:
    let loc = asLocal(parent)
    return loc.typ.typeKind in {IntT, UIntT} and not hasPragma(loc.pragmas, ByrefP) and
      toUniqueId(loc.val) == toUniqueId(value)
  result = takesInteger(parent, value)

proc scanViewReads(r: var ViewReads; n, parent, outer: Cursor; delayed: bool) =
  if n.isSymbol:
    let sym = n.symId
    if sym in r.last:
      if not delayed and parent.exprKind in CallKinds:
        var arg = parent.childCursor
        skip arg
        if arg.hasMore and toUniqueId(arg) == toUniqueId(n):
          let op = viewOperation(parent)
          if op == "len":
            r.last[sym] = r.stmt
            return
          if op == "[]" and outer.symKind == LetY:
            let tmp = asLocal(outer)
            if toUniqueId(tmp.val) == toUniqueId(parent) and
                hasPragma(tmp.pragmas, InlineP) and tmp.typ.typeKind == LentT and
                tmp.typ.childCursor.typeKind in {IntT, UIntT}:
              r.elements[tmp.name.symId] = sym
              r.last[sym] = r.stmt
              return
      r.blocked.incl sym
    elif sym in r.elements:
      let view = r.elements.getOrQuit(sym)
      if not delayed and parent.exprKind == HderefX and readsInteger(outer, parent):
        r.last[view] = r.stmt
      else:
        r.blocked.incl view
  elif n.isTagLit and n.finalIrKind != KillV:
    let blocked = delayed or isRoutine(n.symKind) or n.stmtKind in {TryS, RaiseS}
    var child = sub(n)
    while child.hasMore:
      scanViewReads(r, child, n, parent, blocked)
      skip child

proc readsHolder(r: ViewReads; n: Cursor; holder: SymId): bool =
  if n.isSymbol:
    let s = n.symId
    return s == holder or r.elements.getOrDefault(s) == holder
  if n.isTagLit and n.finalIrKind != KillV:
    var child = sub(n)
    while child.hasMore:
      if readsHolder(r, child, holder): return true
      skip child
  result = false

proc planArm(c: var FirContext; r: ViewReads; arm: Cursor; holder: SymId) =
  ## The whole if is the final reader, so the value is dead at the join.
  ## Work backwards to the last complete child statement that needs it.
  ## Never descend into a loop or the middle of an expression.
  if arm.stmtKind notin {ScopeS, StmtsS}: return
  var stmts: seq[Cursor] = @[]
  var child = sub(arm)
  while child.hasMore:
    stmts.add child
    skip child
  for i in countdown(stmts.high, 0):
    if readsHolder(r, stmts[i], holder):
      if stmts[i].stmtKind in {ScopeS, StmtsS}:
        planArm(c, r, stmts[i], holder)
      else:
        c.p.lastViewReads.mgetOrPut(toUniqueId(stmts[i]), @[]).add holder
      return
  # The branch checkpoint precedes this release. commitThen restores it
  # before analysing the sibling, which may still need the same holder.
  c.p.unreadArms.mgetOrPut(toUniqueId(arm), @[]).add holder

proc planLastViewReads(c: var FirContext; body: Cursor) =
  ## Treat a complete structured statement as one use site. A loop's final
  ## read can retire a view AFTER the loop, never at an iteration boundary.
  if body.stmtKind != StmtsS: return
  var r = ViewReads()
  var owners = initHashSet[SymId]()
  var n = sub(body)
  while n.hasMore:
    if n.symKind in {LetY, VarY}:
      let local = asLocal(n)
      let name = local.name.symId
      if isSeqContainer(local.typ):
        owners.incl name
      elif n.symKind == LetY and local.pragmas.isDotToken and
          isArrayView(local.typ) and not isMutOpenArray(local.typ) and
          viewOperation(local.val) == "toOpenArray":
        var source = local.val.childCursor
        skip source
        if source.hasMore and ((source.isSymbol and source.symId in owners) or
            (source.exprKind == DerefX and source.childCursor.isSymbol)):
          r.last[name] = default(Cursor)
    skip n
  if r.last.len == 0: return
  n = sub(body)
  while n.hasMore:
    r.stmt = n
    scanViewReads(r, n, body, body, false)
    skip n
  for name, last in r.last:
    if not cursorIsNil(last) and name notin r.blocked:
      c.p.lastViewReads.mgetOrPut(toUniqueId(last), @[]).add name
      if last.finalIrKind == IteV:
        var arm = sub(last)
        skip arm # condition
        while arm.hasMore:
          planArm(c, r, arm, name)
          skip arm
