# Included by contracts_fir. Reuse its integer proof engine, including the
# facts common to both incoming paths at a join. A saved slice refers to
# bounds as they were at creation. Save changing endpoints in the same
# journal as integer facts and never read a saved variable's current value.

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

proc sliceOwner(c: var FirContext; value: Cursor): Cursor =
  result = value
  if value.exprKind != DerefX: return
  let places = pointerPlaces(c, value, true)
  if places.len == 1 and places[0].ptrKind == AddressPointer and places[0].loc.isSymbol:
    result = places[0].loc

proc sliceAccess(c: var FirContext; decl, args: Cursor; held: bool;
                 frozen = default(Cursor)): SliceAccess =
  ## Indices are comparable only within the exact same named storage.
  ## A second slice of a descriptor has its own relative index space.
  if not args.hasMore: return SliceAccess()
  let arg = if args.exprKind == HaddrX: args.childCursor else: args
  let base = if cursorIsNil(frozen): sliceOwner(c, arg) else: frozen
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
  result.current = not held

proc readSliceTerm(c: var FirContext; n: Cursor; changing: bool;
                   v: var VarId; offset: var xint): bool =
  ## A signed integer location plus a constant. Check the range of each
  ## operation: a later subtraction must not hide an overflowing addition.
  if n.isIntLit:
    v = VarId(0)
    offset = createXint(n.intVal)
    return true
  if n.isSymbol:
    let s = n.symId
    if s in c.p.aliased or (s notin c.p.stableBounds and
        (not changing or s notin c.p.changingBounds)): return false
    v = getVarId(c, s)
    offset = zero()
    return true
  if n.exprKind notin {AddX, SubX}: return false
  let typ = n.childCursor
  var lhs = typ
  skip lhs
  var rhs = lhs
  skip rhs
  if n.exprKind == AddX and lhs.isIntLit: swap lhs, rhs
  if not rhs.isIntLit or not readSliceTerm(c, lhs, changing, v, offset): return false
  let shift = createXint(rhs.intVal)
  offset = if n.exprKind == SubX: offset - shift else: offset + shift
  result = locFits(c, typ, v, offset)

proc snapshotSliceTerm(c: var FirContext; n: Cursor; holder: SymId) =
  if cursorIsNil(n) or n.isIntLit: return
  var v = VarId(0)
  var offset = zero()
  if not readSliceTerm(c, n, true, v, offset) or v == VarId(0) or
      SymId(v) notin c.p.changingBounds: return
  let id = toUniqueId(n)
  # The slot itself cannot be assigned by user code. The two inequalities
  # are journaled, projected through assignments and intersected at joins.
  # Rechecking a loop body starts a fresh proof for this initializer.
  let slot = derivedIdOf(c, "#slice:" & $cursorToPosition(c.root, n), NoSymId)
  projectOut(c.facts, slot)
  c.facts.add query(slot, v, offset)
  c.facts.add query(v, slot, -offset)
  c.p.sliceSnapshots[id] = BoundSnapshot(slot: slot, holder: holder)

proc snapshotSliceBounds(c: var FirContext; init: Cursor; holder: SymId) =
  if c.p.changingBounds.len == 0 or init.exprKind notin CallKinds or c.rereading: return
  var arg = init.childCursor
  let decl = getType(c.typeCache, arg)
  if systemInstanceName(decl) notin ["toOpenArray", "toMutOpenArray"] and
      regionOperation(decl) != "reborrow": return
  skip arg
  let bounds = sliceBounds(arg, false)
  snapshotSliceTerm(c, bounds.first, holder)
  snapshotSliceTerm(c, bounds.last, holder)

proc sliceTerm(c: var FirContext; access: SliceAccess; n: Cursor;
               v: var VarId; offset: var xint): bool =
  # A copy carried around a back edge can refer to a previous instance
  # of the declaration. In a loop, only the initializing let owns this
  # snapshot. Elsewhere its initializer executes at most once per call.
  if not access.current and toUniqueId(n) in c.p.sliceSnapshots:
    let saved = c.p.sliceSnapshots.getOrQuit(toUniqueId(n))
    if c.rereading or (saved.holder != NoSymId and saved.holder != access.holder):
      return false
    v = saved.slot
    offset = zero()
    return true
  result = readSliceTerm(c, n, access.current, v, offset)

proc boundBefore(c: var FirContext; left, right: SliceAccess): bool =
  let last = left.last
  let first = right.first
  if cursorIsNil(last) or cursorIsNil(first): return false
  if last.isIntLit and first.isIntLit:
    return last.intVal < first.intVal or (left.halfOpen and last.intVal == first.intVal)
  var a = VarId(0)
  var b = VarId(0)
  var x = zero()
  var y = zero()
  if not sliceTerm(c, left, last, a, x) or not sliceTerm(c, right, first, b, y): return false
  # a + x < b + y, or <= for an exclusive upper endpoint.
  if a == b: return x < y or (left.halfOpen and x == y)
  let delta = if left.halfOpen: y - x else: y - x - createXint(1'i32)
  result = proveFact(c, query(a, b, delta)) == Proven

proc disjointIntervals(c: var FirContext; a, b: SliceAccess): bool =
  result = boundBefore(c, a, b) or boundBefore(c, b, a) or
           boundBefore(c, a, a) or boundBefore(c, b, b)

proc convertedSeqSlice(c: var FirContext; loan: BorrowInfo; args: Cursor): SliceAccess =
  ## seq.toOpenArray(first, last) lowers to a whole-sequence converter
  ## followed by a slice on its temporary. The loan refers to the converter.
  ## Recover the outer bounds only from the immutable holder that directly
  ## slices this exact temporary. A named intermediate may be a subview.
  let base = if not cursorIsNil(loan.pointerView): loan.loc
             elif args.exprKind == HderefX: args.childCursor
             else: args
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
      toUniqueId(c.p.inlineVars.getOrQuit(arg.symId)) !=
        toUniqueId(if cursorIsNil(loan.pointerView): loan.loc else: loan.pointerView):
    return SliceAccess()
  result = sliceBounds(arg, false)
  result.owner = base.symId

proc disjointSlice(c: var FirContext; access: SliceAccess; write: Cursor; loan: BorrowInfo): bool =
  if access.owner == NoSymId: return false
  let owner = sliceOwner(c, write)
  let through = not cursorIsNil(loan.pointerView)
  let held = if through: loan.pointerView else: loan.loc
  if not owner.isSymbol or owner.symId != access.owner or held.exprKind notin CallKinds:
    return false
  var args = held.childCursor
  if not args.isSymbol or pool.symIsLocal(args.symId): return false
  let res = tryLoadSym(args.symId)
  if res.status != LacksNothing: return false
  skip args
  var old = if held.exprKind == HcallX and systemInstance(res.decl, "toOpenArray"):
              convertedSeqSlice(c, loan, args)
            else:
              sliceAccess(c, res.decl, args, true,
                          if through: loan.loc else: default(Cursor))
  old.holder = loan.borrower
  result = old.owner == access.owner and disjointIntervals(c, access, old)
