# Included by contracts_fir. Reuse its integer proof engine, including the
# facts common to both incoming paths at a join. A saved slice refers to
# bounds as they were at creation, so only *stable* terms may be read again.

const BorrowRegionsSuffix = "borgq74s3" # lib/std/borrowregions.nim

proc regionOperation(decl: Cursor): string =
  if not isRoutine(decl.symKind): return ""
  let origin = asRoutine(decl, SkipInclBody).typevars
  if origin.typeKind == AtT and origin.childCursor.isSymbol:
    let s = origin.childCursor.symId
    if pool.symModule(s) == BorrowRegionsSuffix: return pool.symBasename(s)
  result = ""

proc sliceBounds(arg: Cursor; element: bool; halfOpen = false): SliceAccess =
  var key = arg
  skip key
  if not key.hasMore: return SliceAccess()
  result = SliceAccess(first: key, halfOpen: halfOpen)
  if not element: skip key
  if not key.hasMore: return SliceAccess()
  result.last = key

proc sliceAccess(c: var FirContext; decl, args: Cursor; held: bool): SliceAccess =
  ## Indices are comparable only within the exact same named storage.
  ## A second slice of a descriptor has its own relative index space.
  if not args.hasMore: return SliceAccess()
  let base = if args.exprKind == HaddrX: args.childCursor else: args
  if not base.isSymbol or base.symId in c.p.inlineVars: return SliceAccess()
  let name = systemInstanceName(decl)
  if name == "toMutOpenArray" or (held and name == "toOpenArray"):
    let typ = skipModifier(getType(c.typeCache, base))
    if not isSeqContainer(typ) and typ.typeKind != ArrayT: return SliceAccess()
    result = sliceBounds(args, false)
  else:
    let op = regionOperation(decl)
    if op == "reborrow": result = sliceBounds(args, false, true)
    elif not held and op == "[]=": result = sliceBounds(args, true)
    else: return SliceAccess()
  result.owner = base.symId

proc sliceTerm(c: var FirContext; n: Cursor; v: var VarId; offset: var xint): bool =
  ## Recognize an immutable signed integer, optionally shifted by a literal.
  ## Exclude mutable variables even when the current path pins their value.
  ## A loop-local let may be a different instance on the next iteration.
  if n.isIntLit:
    v = VarId(0)
    offset = createXint(n.intVal)
    return true
  var base = n
  let shifted = n.exprKind in {AddX, SubX}
  if shifted:
    base = sub(n)
    skip base # type
  if not base.isSymbol or base.symId notin c.p.stableBounds or
      base.symId in c.p.aliased: return false
  v = getVarId(c, base.symId)
  offset = zero()
  if shifted:
    skip base
    if not base.isIntLit: return false
    offset = createXint(base.intVal)
    if n.exprKind == SubX: offset = -offset
    if not locFits(c, n.childCursor, v, offset): return false
  result = true

proc boundBefore(c: var FirContext; last, first: Cursor; halfOpen: bool): bool =
  if cursorIsNil(last) or cursorIsNil(first): return false
  if last.isIntLit and first.isIntLit:
    return last.intVal < first.intVal or (halfOpen and last.intVal == first.intVal)
  var a = VarId(0)
  var b = VarId(0)
  var x = zero()
  var y = zero()
  if not sliceTerm(c, last, a, x) or not sliceTerm(c, first, b, y): return false
  # a + x < b + y, or <= for an exclusive upper endpoint.
  if a == b: return x < y or (halfOpen and x == y)
  let delta = if halfOpen: y - x else: y - x - createXint(1'i32)
  result = proveFact(c, query(a, b, delta)) == Proven

proc disjointIntervals(c: var FirContext; a, b: SliceAccess): bool =
  result = boundBefore(c, a.last, b.first, a.halfOpen) or
           boundBefore(c, b.last, a.first, b.halfOpen) or
           boundBefore(c, a.last, a.first, a.halfOpen) or
           boundBefore(c, b.last, b.first, b.halfOpen)

proc convertedSeqSlice(c: var FirContext; loan: BorrowInfo; args: Cursor): SliceAccess =
  ## seq.toOpenArray(first, last) lowers to a whole-sequence converter
  ## followed by a slice on its temporary. The loan refers to the converter.
  ## Recover the outer bounds only from the immutable holder that directly
  ## slices this exact temporary. A named intermediate may be a subview.
  let base = if args.exprKind == HderefX: args.childCursor else: args
  if not base.isSymbol or not isSeqContainer(skipModifier(getType(c.typeCache, base))):
    return SliceAccess()
  var after = args
  skip after
  if after.hasMore: return SliceAccess()
  let local = getLocalInfo(c.typeCache, loan.borrower)
  if local.kind != LetY or cursorIsNil(local.val) or local.val.exprKind notin CallKinds:
    return SliceAccess()
  var arg = local.val.childCursor
  if not systemInstance(getType(c.typeCache, arg), "toOpenArray"): return SliceAccess()
  skip arg
  if not arg.isSymbol or arg.symId notin c.p.inlineVars or
      toUniqueId(c.p.inlineVars.getOrQuit(arg.symId)) != toUniqueId(loan.loc):
    return SliceAccess()
  result = sliceBounds(arg, false)
  result.owner = base.symId

proc disjointSlice(c: var FirContext; access: SliceAccess; write: Cursor; loan: BorrowInfo): bool =
  let held = loan.loc
  if access.owner == NoSymId or not write.isSymbol or write.symId != access.owner or
      held.exprKind notin CallKinds: return false
  var args = held.childCursor
  if not args.isSymbol or pool.symIsLocal(args.symId): return false
  let res = tryLoadSym(args.symId)
  if res.status != LacksNothing: return false
  skip args
  let old = if held.exprKind == HcallX and systemInstance(res.decl, "toOpenArray"):
              convertedSeqSlice(c, loan, args)
            else:
              sliceAccess(c, res.decl, args, true)
  result = old.owner == access.owner and disjointIntervals(c, access, old)
