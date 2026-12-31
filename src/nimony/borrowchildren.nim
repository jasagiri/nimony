# Included by contracts_fir. A re-slice copies a MutOpenArray descriptor.
# The normal borrow follows the backing storage, so it prevents a resize
# but does not by itself distinguish writes by parent and child.

type ChildBounds = object
  first, last: int64 # inclusive, in the immediate parent's index space

func childBounds(arg: Cursor; element: bool): ChildBounds =
  result = ChildBounds(first: low(int64), last: high(int64))
  var key = arg
  skip key
  if not key.hasMore: return
  if key.isIntLit: result.first = key.intVal
  if not element: skip key
  if key.hasMore and key.isIntLit: result.last = key.intVal

func intersectsChild(a, b: ChildBounds): bool =
  a.first <= a.last and b.first <= b.last and a.first <= b.last and b.first <= a.last

proc checkChildAccess(c: var FirContext; arg, call: Cursor; operation: string) =
  ## Only compare siblings with the exact same parent symbol. A dynamic
  ## endpoint remains unbounded, even if its variable has a known value now.
  var access = ChildBounds(first: low(int64), last: high(int64))
  if operation in ["[]=", "[]", "toMutOpenArray", "toOpenArray"]:
    access = childBounds(arg, operation in ["[]=", "[]"])
  var conflict = NoSymId
  for loan in c.p.flow.borrows.held:
    if loan.borrower == arg.symId or loan.childView notin c.p.mutableChildren: continue
    let init = c.p.mutableChildren.getOrQuit(loan.childView)
    if toUniqueId(init) == toUniqueId(call): continue
    var source = init
    var held = ChildBounds(first: low(int64), last: high(int64))
    if not init.isSymbol:
      source = init.childCursor
      if operation == "toOpenArray" and systemInstance(getType(c.typeCache, source), "toOpenArray"):
        continue
      skip source
      held = childBounds(source, false)
    if source.symId == arg.symId and intersectsChild(access, held):
      conflict = loan.borrower
      break
  if conflict != NoSymId:
    buildErr c, arg.info, "'" & asNimCode(arg.symId) & "' has an overlapping reborrow in '" &
      asNimCode(conflict) & "'"

proc checkMutableChildren(c: var FirContext; call: Cursor) =
  if c.p.mutableChildren.len == 0: return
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
    if arg.isSymbol and isMutOpenArray(skipModifier(formal.typ)):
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
  if src.isSymbol and isMutOpenArray(skipModifier(getType(c.typeCache, src))):
    # A direct descriptor copy reborrows the whole view without a call.
    if init.isSymbol: checkChildAccess(c, src, init, "")
    let id = toUniqueId(init)
    c.p.mutableChildren[id] = init
    for loan in loans.mitems: loan.childView = id
