# Included by contracts_fir. A re-slice copies a MutOpenArray descriptor.
# The normal borrow follows the backing storage, so it prevents a resize
# but does not by itself distinguish writes by parent and child.

proc childParent(c: var FirContext; source: Cursor): Cursor =
  ## A read-only slice of a MutOpenArray uses a hoisted conversion to
  ## openArray. Only a whole-view conversion preserves the index origin.
  result = source
  if source.isSymbol and source.symId in c.p.inlineVars:
    let init = c.p.inlineVars.getOrQuit(source.symId)
    if init.exprKind in CallKinds:
      var arg = init.childCursor
      if systemInstance(getType(c.typeCache, arg), "toOpenArray"):
        skip arg
        if arg.isSymbol:
          let parent = arg
          skip arg
          if not arg.hasMore and isMutOpenArray(skipModifier(getType(c.typeCache, parent))):
            result = parent

proc checkChildAccess(c: var FirContext; arg, call: Cursor; operation: string; receiver = default(Cursor)) =
  ## Only compare siblings with the exact same parent symbol.
  var access = SliceAccess()
  if operation in ["[]=", "[]", "toMutOpenArray", "toOpenArray"]:
    let bounds = if cursorIsNil(receiver): arg else: receiver
    access = sliceBounds(bounds, operation in ["[]=", "[]"])
    access.current = true
  var conflict = NoSymId
  for loan in c.p.flow.borrows.held:
    if loan.borrower == arg.symId or loan.childView notin c.p.mutableChildren: continue
    let init = c.p.mutableChildren.getOrQuit(loan.childView)
    if toUniqueId(init) == toUniqueId(call): continue
    var source = init
    var held = SliceAccess()
    if not init.isSymbol:
      source = init.childCursor
      if operation == "toOpenArray" and systemInstance(getType(c.typeCache, source), "toOpenArray"):
        continue
      skip source
      held = sliceBounds(source, false)
      held.holder = loan.borrower
    if childParent(c, source).symId == arg.symId and not disjointIntervals(c, access, held):
      conflict = loan.borrower
      break
  if conflict != NoSymId:
    buildErr c, arg.info, "'" & asNimCode(arg.symId) & "' has an overlapping reborrow in '" &
      asNimCode(conflict) & "'"

proc checkMutableChildren(c: var FirContext; call: Cursor) =
  if c.p.mutableChildren.len == 0 or toUniqueId(call) in c.p.boundedConversions: return
  var arg = call.childCursor
  let decl = getType(c.typeCache, arg)
  var params = skipProcTypeToParams(decl)
  if not params.isParamsTag: return
  params = sub(params)
  skip arg
  var operation = systemInstanceName(decl)
  if operation == "len": return
  while params.hasMore and arg.hasMore:
    let formal = takeLocal(params, SkipFinalParRi)
    if operation == "toOpenArray" and arg.isSymbol and arg.symId in c.p.inlineVars and
        toUniqueId(c.p.inlineVars.getOrQuit(arg.symId)) in c.p.boundedConversions:
      let parent = childParent(c, arg)
      if parent.symId != arg.symId: checkChildAccess(c, parent, call, operation, arg)
    elif arg.isSymbol and isMutOpenArray(skipModifier(formal.typ)):
      # A mutable index expression can yield a var result that the caller
      # writes through, even when the call itself only computes an address.
      checkChildAccess(c, arg, call, operation)
    skip arg
    operation = ""

proc rememberMutableChild(c: var FirContext; init: Cursor; loans: var seq[BorrowInfo]) =
  ## Tag the loan, not the variable. A rebind can replace the range, and
  ## two branches may assign different slices of the very same sequence.
  var src = init
  if init.exprKind in CallKinds:
    src = init.childCursor
    if systemInstanceName(getType(c.typeCache, src)) notin ["toMutOpenArray", "toOpenArray"]:
      return
    skip src
    src = childParent(c, src)
  if src.isSymbol and isMutOpenArray(skipModifier(getType(c.typeCache, src))):
    # A direct descriptor copy reborrows the whole view without a call.
    if init.isSymbol: checkChildAccess(c, src, init, "")
    let id = toUniqueId(init)
    c.p.mutableChildren[id] = init
    for loan in loans.mitems: loan.childView = id
