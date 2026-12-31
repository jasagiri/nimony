# Included by contracts_fir. A pointer value describes storage, not a loan.
# Only reading a view from it or through it creates a loan. Keep the facts
# in the flow journal so that snapshots survive a later pointer assignment.

const MaxPointerDepth = 24

proc rawPointerType(t: Cursor): bool =
  if cursorIsNil(t): return false
  let typ = skipModifier(t)
  result = typ.typeKind in {PtrT, PointerT} or
    (typ.isSymbol and toTypeImpl(typ).typeKind in {PtrT, PointerT})

proc refPointerType(t: Cursor): bool =
  if cursorIsNil(t): return false
  let typ = skipModifier(t)
  result = typ.typeKind == RefT or (typ.isSymbol and toTypeImpl(typ).typeKind == RefT)

proc addPointerValues(c: var FirContext; value: Cursor; dest: var seq[BorrowInfo];
                      depth: int)

proc refCells(c: var FirContext; root: SymId): seq[int] =
  result = @[]
  for fact in c.p.flow.borrows:
    if fact.ptrKind == RefCell and fact.borrower == root and fact.slots.len == 0:
      result.add toUniqueId(fact.loc)

proc freezePointer(c: var FirContext; n: Cursor; root: SymId) =
  # The address of r.field follows the object, even if r is redirected.
  # A loop can reach the same addr expression with several allocations.
  if not throughPointer(c, n, {RefT}): return
  let key = toUniqueId(n)
  var sites = c.p.pointerCells.getOrDefault(key)
  for site in refCells(c, root):
    if site notin sites: sites.add site
  c.p.pointerCells[key] = sites

proc addressRootsOverlap(c: var FirContext; a, b: Cursor; ra, rb: SymId): bool =
  result = ra == rb
  let x = toUniqueId(a)
  let y = toUniqueId(b)
  # An unknown pointee may still be shared through a direct copy.
  # Rebinding its pointer slot does not write to that storage.
  if (x in c.p.opaquePlaces) != (y in c.p.opaquePlaces): return false
  if c.p.pointerCells.len == 0: return
  if x notin c.p.pointerCells and y notin c.p.pointerCells: return
  let left = if x in c.p.pointerCells: c.p.pointerCells.getOrQuit(x) else: refCells(c, ra)
  let right = if y in c.p.pointerCells: c.p.pointerCells.getOrQuit(y) else: refCells(c, rb)
  if left.len > 0 and right.len > 0:
    for site in left:
      if site in right: return true
    return false
  if not result: result = stableRefRoot(c, ra) == stableRefRoot(c, rb)

proc resolvePointerHolders(c: var FirContext; places: var seq[BorrowInfo]) =
  # Loading or replacing a descriptor needs the current holder of the
  # original object. Reusing the old variable after r = newObject would
  # read the new object's loans and retire the wrong ones on a write.
  if c.p.pointerCells.len == 0: return
  let count = places.len
  for i in 0 ..< count:
    let place = places[i]
    let key = toUniqueId(place.loc)
    if key notin c.p.pointerCells: continue
    let old = locRootSym(c, place.loc)
    if old == NoSymId: continue
    var first = true
    for site in c.p.pointerCells.getOrQuit(key):
      var holder = NoSymId
      for b in c.p.flow.borrows:
        if b.ptrKind == RefCell and b.slots.len == 0 and toUniqueId(b.loc) == site:
          holder = b.borrower
          if holder == old: break
      if holder == NoSymId: continue
      var current = place
      if holder != old:
        let pair = (key, holder)
        if pair notin c.p.pointerHolders:
          var name = createTokenBuf(1)
          name.addSymUse holder, place.loc.info
          var map = initTable[SymId, Cursor]()
          map[old] = cursorAt(name, 0)
          var buf = createTokenBuf(8)
          addSubstituted(buf, place.loc, map)
          c.p.pointerHolders[pair] = cursorAt(buf, 0)
        current.loc = c.p.pointerHolders.getOrQuit(pair)
      if first:
        places[i] = current
        first = false
      else:
        places.add current

proc projectPointer(c: var FirContext; selector, base: Cursor; kind: ExprKind): Cursor =
  # Project an actual field or index onto the pointee. Reuse each projected
  # cursor across loop replays: the borrow journal keys locations by identity.
  let key = (toUniqueId(selector), toUniqueId(base))
  if key in c.p.pointerProjections: return c.p.pointerProjections.getOrQuit(key)
  # Recursive casts can walk the same path on successive iterations.
  # Widen to the owner before the path grows without bound.
  if selectorDepth(c, base, true) >= MaxPointerDepth: return locRoot(c, base, true)
  var buf = createTokenBuf(8)
  buf.addParLe(kind, selector.info)
  buf.addSubtree base
  if kind != DerefX:
    var arg = selector.childCursor
    skip arg
    while arg.hasMore: takeTree buf, arg
  buf.addParRi()
  result = cursorAt(buf, 0)
  c.p.pointerProjections[key] = result
  if toUniqueId(base) in c.p.opaquePlaces: c.p.opaquePlaces.incl toUniqueId(result)
  if toUniqueId(base) in c.p.pointerCells:
    c.p.pointerCells[toUniqueId(result)] = c.p.pointerCells.getOrQuit(toUniqueId(base))

proc opaquePlace(c: var FirContext; use, base: Cursor; kind: ExprKind): Cursor =
  result = projectPointer(c, use, base, kind)
  c.p.opaquePlaces.incl toUniqueId(result)

proc addPointerPlace(c: var FirContext; n: Cursor; follow: bool;
                     dest: var seq[BorrowInfo]; depth: int; takingAddress = false) =
  if depth > MaxPointerDepth or cursorIsNil(n) or toUniqueId(n) in c.p.opaquePlaces: return
  if n.isSymbol:
    if followsInto(c, n, follow):
      let init = c.p.inlineVars.getOrQuit(n.symId)
      addPointerPlace(c, init, follow, dest, depth + 1, takingAddress)
    return
  if not n.isTagLit: return
  let first = dest.len
  let kind = n.exprKind
  # Keep the language's explicit uncheckedBorrow(x) = addr(x)[] escape.
  # The alias map applies to a stored pointer, not this immediate pair.
  if kind == DerefX and n.childCursor.exprKind == AddrX: return
  if kind in {DerefX, DdotX, PatX} and
      (kind == PatX or rawPointerType(getType(c.typeCache, n.childCursor))):
    addPointerValues(c, n.childCursor, dest, depth + 1)
    for i in first ..< dest.len:
      if dest[i].ptrKind == IndirectPointer:
        # An offset from an opaque address still denotes the same
        # abstract pointer. In particular p = addr p[1] in a loop must
        # reach a fixed point rather than appending another index.
        if not takingAddress or kind == DdotX:
          dest[i].loc = opaquePlace(c, n, dest[i].loc, kind)
      elif kind == DdotX:
        dest[i].loc = projectPointer(c, n, dest[i].loc, DotX)
      elif kind == PatX and dest[i].loc.exprKind == ArratX:
        # An unchecked-array index is relative to the stored address.
        # Without a proven offset the whole backing array can overlap.
        dest[i].loc = dest[i].loc.childCursor
    return
  let inner = locInner(c, n, follow)
  if cursorIsNil(inner) or not inner.hasMore: return
  if kind in CallKinds and inner.exprKind != HaddrX and rawPointerType(getType(c.typeCache, inner)) and
      isArrayView(callValueType(c, n)):
    addPointerValues(c, inner, dest, depth + 1)
    for i in first ..< dest.len:
      if dest[i].ptrKind == IndirectPointer:
        dest[i].loc = opaquePlace(c, n, dest[i].loc, DerefX)
      elif dest[i].ptrKind == AddressPointer and dest[i].loc.exprKind == ArratX:
        dest[i].loc = dest[i].loc.childCursor
    return
  addPointerPlace(c, inner, follow, dest, depth + 1)
  if kind in {DotX, DdotX, ArratX, TupatX, AtX, DerefX}:
    for i in first ..< dest.len:
      dest[i].loc = projectPointer(c, n, dest[i].loc, kind)

proc pointerPlaces(c: var FirContext; n: Cursor; follow: bool): seq[BorrowInfo] =
  result = @[]
  if c.p.hasPointers or n.exprKind in {DerefX, DdotX, PatX}:
    addPointerPlace(c, n, follow, result, 0)

proc actualPointerPath(c: var FirContext; path, params, args: Cursor): Cursor =
  # Substitute only a callee path rooted at a formal. Callee indices and
  # arbitrary expressions have no meaning in the caller's environment.
  result = default(Cursor)
  let name = extractSymId(path)
  if name != NoSymId: return callbackActual(params, args, name)
  let kind = path.exprKind
  if kind notin {DotX, DdotX, DerefX, TupatX, AddrX}: return
  let base = actualPointerPath(c, path.childCursor, params, args)
  if cursorIsNil(base): return
  if base.exprKind == AddrX:
    if kind == DerefX: return base.childCursor
    if kind == DdotX: return projectPointer(c, path, base.childCursor, DotX)
  result = projectPointer(c, path, base, kind)

proc pointerActual(c: var FirContext; value, params, args: Cursor;
                   dest: var seq[BorrowInfo]; depth: int): bool =
  var path = value
  while path.exprKind in ConvKinds: path = locInner(c, path, false)
  if path.exprKind == NilX: return true
  let actual = actualPointerPath(c, path, params, args)
  if cursorIsNil(actual): return false
  addPointerValues(c, actual, dest, depth + 1)
  result = true

proc addPointerValues(c: var FirContext; value: Cursor; dest: var seq[BorrowInfo];
                      depth: int) =
  if cursorIsNil(value) or depth > MaxPointerDepth: return
  let first = dest.len
  if value.isSymbol:
    if value.symId in c.p.inlineVars:
      let init = c.p.inlineVars.getOrQuit(value.symId)
      addPointerValues(c, init, dest, depth + 1)
    else:
      for b in c.p.flow.borrows:
        if b.ptrKind != NoPointer and b.borrower == value.symId: dest.add b
    if dest.len == first and rawPointerType(getLocalInfo(c.typeCache, value.symId).typ):
      # A parameter or an opaque pointer still has a stable spelling for
      # direct copies. Its physical address is not known to this procedure.
      dest.add BorrowInfo(ptrKind: IndirectPointer, loc: value, info: value.info)
    return
  if not value.isTagLit: return
  case value.exprKind
  of AddrX:
    let operand = value.childCursor
    addPointerPlace(c, operand, true, dest, depth + 1, takingAddress = true)
    if first == dest.len:
      let root = locRootSym(c, operand)
      if root == NoSymId: return
      freezePointer(c, operand, root)
      dest.add BorrowInfo(ptrKind: AddressPointer, loc: operand, info: value.info)
  of CallKinds:
    if not rawPointerType(callValueType(c, value)): return
    # A pointer result may forward an input, possibly from either arm
    # of a branch. Do not invent aliases for ignored arguments.
    var arg = value.childCursor
    let decl = getType(c.typeCache, arg)
    let body = callbackBody(decl)
    var params = skipProcTypeToParams(decl)
    if not params.isParamsTag: return
    skip arg
    var returned = default(Cursor)
    var temps: seq[(SymId, Cursor)] = @[]
    if resultExpression(body, returned, temps) and temps.len == 0 and
        pointerActual(c, returned, params, arg, dest, depth): return
    params = params.childCursor
    while arg.hasMore and params.hasMore:
      let param = takeLocal(params, SkipFinalParRi)
      if cursorIsNil(body) or mentions(body, param.name.symId):
        if rawPointerType(param.typ):
          addPointerValues(c, arg, dest, depth + 1)
        elif arg.exprKind == HaddrX and param.typ.typeKind in {MutT, OutT}:
          dest.add BorrowInfo(ptrKind: AddressPointer, loc: arg.childCursor, info: value.info)
      skip arg
  of ConvKinds:
    # Only conversions between pointer types retain address provenance.
    if rawPointerType(value.childCursor):
      addPointerValues(c, locInner(c, value, false), dest, depth + 1)
  of NewrefX:
    dest.add BorrowInfo(ptrKind: RefCell, loc: value, info: value.info)
  of OconstrX, TupconstrX, AconstrX, NewobjX:
    if value.exprKind == NewobjX:
      dest.add BorrowInfo(ptrKind: RefCell, loc: value, info: value.info)
    for item, slot in constructorItems(value):
      let start = dest.len
      addPointerValues(c, item, dest, depth + 1)
      for i in start ..< dest.len: dest[i].slots.add slot
  of DotX, DdotX, ArratX, TupatX, DerefX:
    if value.exprKind in {DerefX, DdotX} and rawPointerType(getType(c.typeCache, value.childCursor)):
      var places: seq[BorrowInfo] = @[]
      addPointerPlace(c, value, true, places, depth + 1)
      resolvePointerHolders(c, places)
      for place in places:
        if place.ptrKind == AddressPointer:
          addPointerValues(c, place.loc, dest, depth + 1)
    elif value.exprKind != DerefX:
      addPointerValues(c, value.childCursor, dest, depth + 1)
      # An allocation identity is metadata of the ref itself, never a
      # possible value of one of its fields.
      for i in countdown(dest.high, first):
        if dest[i].ptrKind == RefCell and dest[i].slots.len == 0: dest.del i
      projectBorrows(dest, first, [borrowSlot(c, value)])
      if dest.len == first and rawPointerType(getType(c.typeCache, value)):
        let root = locRootSym(c, value)
        if root != NoSymId and (isParamLike(getLocalInfo(c.typeCache, root).kind) or
            outlivesProc(c, root)):
          dest.add BorrowInfo(ptrKind: IndirectPointer, loc: value, info: value.info)
  of HderefX, HaddrX, BaseobjX:
    addPointerValues(c, locInner(c, value, true), dest, depth + 1)
  else: discard

proc pointerValues(c: var FirContext; value: Cursor): seq[BorrowInfo] =
  result = @[]
  addPointerValues(c, value, result, 0)

proc bindPointers(c: var FirContext; name: SymId; values: openArray[BorrowInfo];
                  slots: openArray[BorrowSlot] = []; replace = false) =
  if name == NoSymId: return
  if replace and c.p.flow.borrows.len > 0:
    c.p.flow.borrows.endPointersOf(name, slots)
  for origin in values:
    if origin.ptrKind != RefCell: c.p.hasPointers = true
    var fact = origin
    fact.borrower = name
    for slot in slots: fact.slots.add slot
    # Linking a list in a loop can keep adding .next to the same
    # origin. A deep aggregate conservatively carries the pointer for
    # every subfield of its known prefix. Never promote a nested ref's
    # allocation identity to the parent when truncating a path.
    if fact.slots.len > MaxLocationDepth:
      if fact.ptrKind == RefCell: continue
      var prefix: seq[BorrowSlot] = @[]
      for i in fact.slots.len - MaxLocationDepth ..< fact.slots.len:
        prefix.add fact.slots[i]
      fact.slots = prefix
    c.p.flow.borrows.incl fact

proc addPointerLoan(c: var FirContext; b: BorrowInfo; dest: var seq[BorrowInfo]) =
  let places = pointerPlaces(c, b.loc, true)
  if places.len == 0:
    dest.add b
  else:
    # Freeze the referent when the view is made. Rebinding the pointer
    # later does not move a view which was already handed out.
    for place in places:
      var loan = b
      # Keep the original call's bound cursors. Reconstructing the call
      # would sever their identities from the captured integer facts.
      if b.loc.exprKind in CallKinds and place.ptrKind == AddressPointer and
          place.loc.isSymbol:
        var arg = b.loc.childCursor
        skip arg
        if arg.exprKind == HaddrX: arg = arg.childCursor
        if arg.exprKind == DerefX: loan.pointerView = b.loc
      loan.loc = place.loc
      dest.add loan

proc definitePointer(places: openArray[BorrowInfo]): bool =
  # A join may have two different addr nodes for exactly the same location.
  if places.len == 0: return false
  for place in places:
    if place.ptrKind != AddressPointer or not sameTrees(places[0].loc, place.loc): return false
  result = true

proc storePointerField(c: var FirContext; target: Cursor; values: openArray[BorrowInfo];
                       replace: bool) =
  var slots: seq[BorrowSlot] = @[]
  var owner = borrowHolder(c, target, slots)
  if owner == NoSymId and target.exprKind == DdotX and target.childCursor.isSymbol:
    # Even a ref without any view fields may contain a pointer.
    let name = target.childCursor.symId
    if refCells(c, name).len > 0:
      owner = name
      slots.add borrowSlot(c, target)
  if owner == NoSymId: return
  bindPointers(c, owner, values, slots, replace)
  if slots.len == 0: return
  let sites = refCells(c, owner)
  if sites.len == 0: return
  var peers: seq[SymId] = @[]
  for b in c.p.flow.borrows:
    if b.ptrKind == RefCell and b.borrower != owner and b.slots.len == 0 and
        toUniqueId(b.loc) in sites and b.borrower notin peers:
      peers.add b.borrower
  for peer in peers:
    let certain = replace and sites.len == 1 and refCells(c, peer).len == 1
    bindPointers(c, peer, values, slots, certain)

proc storePointerValues(c: var FirContext; n: Cursor; values: openArray[BorrowInfo];
                        replace: bool) =
  if c.p.flow.borrows.len == 0 and values.len == 0: return
  if n.exprKind == TupconstrX:
    var part = n.childCursor
    skip part # tuple type
    var index = 0'i64
    while part.hasMore:
      var fields = @values
      projectBorrows(fields, 0, [BorrowSlot(index: index)])
      storePointerValues(c, part, fields, replace)
      inc index
      skip part
    return
  var places = pointerPlaces(c, n, true)
  if places.len == 0:
    storePointerField(c, n, values, replace)
  else:
    resolvePointerHolders(c, places)
    let certain = replace and definitePointer(places)
    for place in places:
      if place.ptrKind == AddressPointer:
        storePointerField(c, place.loc, values, certain)

proc storePointerViews(c: var FirContext; n, value: Cursor; carried: openArray[BorrowInfo];
                       call: var CallContext): bool =
  # p[].view = v writes the holder, not the pointer variable. A write
  # through a may-alias adds v to all candidates without retiring old loans.
  var places = pointerPlaces(c, n, true)
  if places.len == 0: return false
  resolvePointerHolders(c, places)
  let certain = definitePointer(places)
  for site in places:
    let target = site.loc
    var escaping = escapingStoreRoot(c, target)
    if site.ptrKind == IndirectPointer:
      let root = locRootSym(c, target)
      if root != NoSymId and isParamLike(localInfoOf(c, root).kind): escaping = root
    if escaping != NoSymId:
      checkBorrowOutlivesProc(c, value, carried, escaping, rawStore = true)
      if escaping == c.p.resultSym: checkResultBorrow(c, value, carried)
    if site.ptrKind != AddressPointer: continue
    var slots: seq[BorrowSlot] = @[]
    let holder = borrowHolder(c, target, slots)
    if holder == NoSymId or (holder != c.p.resultSym and outlivesProc(c, holder)): continue
    var fromSelf = false
    for b in carried:
      if overlaps(c, target, true, b.loc, true): fromSelf = true
    if certain and not fromSelf:
      endStoredField(c, holder, slots)
      call.borrower = holder
    for b in carried:
      if not borrowMode(c, b.loc).isTracked or overlaps(c, target, true, b.loc, true): continue
      var loan = b
      loan.borrower = holder
      for slot in slots: loan.slots.add slot
      includeStoredBorrow(c, loan)
  result = true

proc matchesPointer(n: Cursor; input: BorrowInfo): bool =
  # A formal may carry a pointer as a field. Only match that field.
  var it = n
  for slot in input.slots:
    if it.exprKind notin {DdotX, DotX, ArratX, TupatX}: return false
    var key = it.childCursor
    skip key
    if it.exprKind in {DdotX, DotX}:
      if not key.isSymbol or key.symId != slot.field: return false
    elif it.exprKind == TupatX and key.isIntLit and key.intVal != slot.index:
      return false
    it = it.childCursor
  result = extractSymId(it) == input.borrower

proc pointerWritePath(c: var FirContext; n: Cursor; aliases: Table[SymId, Cursor];
                      input: BorrowInfo): Cursor =
  # Map a formal's fields onto its actual address so that a mutator of
  # p.right does not also write p.left. Foreign indices are not constants
  # in the caller's context, so stop at the enclosing array.
  result = default(Cursor)
  if matchesPointer(n, input): return input.loc
  if n.isSymbol:
    if n.symId in aliases: return aliases.getOrQuit(n.symId)
  elif n.exprKind in {DdotX, DerefX, DotX, TupatX, HderefX, ArratX, PatX, AtX, AddrX} + ConvKinds:
    let inner = pointerWritePath(c, locInner(c, n, false), aliases, input)
    if cursorIsNil(inner): return
    case n.exprKind
    of DdotX, DotX: result = projectPointer(c, n, inner, DotX)
    of TupatX: result = projectPointer(c, n, inner, TupatX)
    else: result = inner

proc pointerWrites(c: var FirContext; n: Cursor; aliases: var Table[SymId, Cursor];
                   input: BorrowInfo; writes: var seq[Cursor]; forwarded = false)

proc forwardedWrites(c: var FirContext; call, actual, storage: Cursor;
                     writes: var seq[Cursor]) =
  # Follow one direct forwarding call. Recursion and opaque callees
  # conservatively count as possible writers.
  var arg = call.childCursor
  if arg.isSymbol and not pool.symIsLocal(arg.symId):
    let res = tryLoadSym(arg.symId)
    if res.status == LacksNothing:
      let body = callbackBody(res.decl)
      if not cursorIsNil(body):
        var params = skipProcTypeToParams(res.decl)
        if params.isParamsTag:
          params = params.childCursor
          skip arg
          while params.hasMore and arg.hasMore:
            let param = takeLocal(params, SkipFinalParRi)
            if toUniqueId(arg) == toUniqueId(actual):
              var aliases = initTable[SymId, Cursor]()
              let input = BorrowInfo(borrower: param.name.symId, loc: storage)
              pointerWrites(c, body, aliases, input, writes, true)
              return
            skip arg
  writes.add storage

proc pointerWrites(c: var FirContext; n: Cursor; aliases: var Table[SymId, Cursor];
                   input: BorrowInfo; writes: var seq[Cursor]; forwarded = false) =
  if not n.isTagLit or isRoutine(n.symKind): return
  let arg = n.childCursor
  if n.symKind in {LetY, VarY}:
    let binding = asLocal(n)
    if binding.val.exprKind == AddrX or binding.val.isSymbol or rawPointerType(binding.typ):
      let target = pointerWritePath(c, binding.val, aliases, input)
      if not cursorIsNil(target): aliases[binding.name.symId] = target
  elif n.stmtKind == AsgnS and arg.isSymbol:
    var right = arg
    skip right
    let target = pointerWritePath(c, right, aliases, input)
    if not cursorIsNil(target):
      # Two assignments in different arms may point at different fields.
      if arg.symId in aliases and not sameTrees(aliases.getOrQuit(arg.symId), target):
        aliases[arg.symId] = input.loc
      else:
        aliases[arg.symId] = target
  # Replacing the pointer variable, including a var ptr formal, does
  # not mutate the previous pointee.
  if (n.exprKind == HaddrX or n.stmtKind in {AsgnS, IncS, DecS}) and
      extractSymId(arg) == NoSymId and not matchesPointer(arg, input):
    let written = pointerWritePath(c, arg, aliases, input)
    if not cursorIsNil(written): writes.add written
  var x = arg
  while x.hasMore:
    if n.exprKind in CallKinds:
      var storage = default(Cursor)
      if matchesPointer(x, input): storage = input.loc
      elif x.isSymbol and x.symId in aliases: storage = aliases.getOrQuit(x.symId)
      if not cursorIsNil(storage):
        if forwarded: writes.add storage
        else: forwardedWrites(c, n, x, storage, writes)
    pointerWrites(c, x, aliases, input, writes, forwarded)
    skip x

type PointerStore = object
  target: Cursor
  values: seq[BorrowInfo]
  certain: bool

proc pointerStores(c: var FirContext; n, params, args: Cursor;
                   stores: var seq[PointerStore]; certain: bool) =
  # A direct assignment can replace a var ptr, a ptr field or a slot
  # reached through ptr ptr T. Collect effects before changing any actual.
  if not n.isTagLit or isRoutine(n.symKind): return
  var part = n.childCursor
  if n.stmtKind == AsgnS:
    if part.exprKind notin {DerefX, HderefX, DdotX, DotX, TupatX}: return
    let target = actualPointerPath(c, part, params, args)
    if cursorIsNil(target) or not rawPointerType(getType(c.typeCache, target)): return
    skip part
    var values: seq[BorrowInfo] = @[]
    if pointerActual(c, part, params, args, values, 0):
      stores.add PointerStore(target: target, values: values, certain: certain)
    return
  var sole = certain and n.stmtKind in {StmtsS, ScopeS} and part.hasMore
  if sole:
    var rest = part
    skip rest
    sole = not rest.hasMore
  while part.hasMore:
    pointerStores(c, part, params, args, stores, sole)
    skip part

proc pointerCall(c: var FirContext; decl, params, args: Cursor; exchanged: bool;
                 justBorrowed: SymId) =
  # A ptr passed by value can change its pointee, but never the caller's
  # pointer slot. A var ptr can additionally receive compatible inputs.
  if not c.p.hasPointers or exchanged or not params.isParamsTag: return
  let body = callbackBody(decl)
  var formal = params.childCursor
  var arg = args
  var updates: seq[Cursor] = @[]
  var inputs: seq[BorrowInfo] = @[]
  var hasRaw = false
  while arg.hasMore and formal.hasMore:
    let param = takeLocal(formal, SkipFinalParRi)
    let x = if arg.exprKind == HaddrX: arg.childCursor else: arg
    let raw = rawPointerType(param.typ)
    if raw or x.isSymbol or x.exprKind in {OconstrX, TupconstrX, AconstrX}:
      let values = pointerValues(c, x)
      if raw:
        hasRaw = true
        if param.typ.typeKind in {MutT, OutT}: updates.add x
        for b in values: inputs.add b
      for b in values:
        if b.ptrKind notin {AddressPointer, IndirectPointer}: continue
        if not raw and b.slots.len == 0: continue
        var writes: seq[Cursor] = @[]
        var input = b
        input.borrower = param.name.symId
        if b.ptrKind == IndirectPointer:
          input.loc = opaquePlace(c, arg, b.loc, DerefX)
        if cursorIsNil(body):
          writes.add input.loc
        else:
          var aliases = initTable[SymId, Cursor]()
          pointerWrites(c, body, aliases, input, writes)
        for path in writes:
          checkBorrowConflict(c, path, arg.info, justBorrowed = justBorrowed)
    skip arg
  var stores: seq[PointerStore] = @[]
  if hasRaw and not cursorIsNil(body): pointerStores(c, body, params, args, stores, true)
  for update in updates:
    var replaced = false
    for store in stores:
      if store.certain and sameTrees(store.target, update): replaced = true
    if not replaced: storePointerValues(c, update, inputs, replace = false)
  for store in stores:
    storePointerValues(c, store.target, store.values, replace = store.certain)
