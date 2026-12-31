import std/[assertions, sets, tables]
from std/strutils import startsWith
include ".." / lib / nifprelude
import nimony_model, decls, xints, semdata, programs, nifconfig, builtintypes
import ".." / models / tags

const
  DefaultSetElements* = createXint(1'u64 shl 8)
  MaxSetElements* = createXint(1'u64 shl 16)

func typebits*(config: NifConfig; n: NifToken): int =
  if n.isIntLit: result = n.soperand.int  # nifcore stores small ints inline
  else: result = 0
func isOrdinalTypeKind*(kind: TypeKind): bool {.inline.} =
  result = kind in {EnumT, IntT, UIntT, CharT, BoolT, RangetypeT}

proc isOrdinalType*(typ: TypeCursor; allowEnumWithHoles: bool = false): bool =
  case typ.kind
  of Symbol:
    let s = tryLoadSym(typ.symId)
    if s.status != LacksNothing:
      return false
    if s.decl.symKind != TypeY:
      return false
    let decl = asTypeDecl(s.decl)
    case decl.body.typeKind
    of EnumT, AnumT:
      result = true
    of HoleyEnumT:
      result = allowEnumWithHoles
    of DistinctT:
      # check base type
      var baseType = decl.body
      inc baseType # skip distinct tag
      result = isOrdinalType(baseType, allowEnumWithHoles)
    else:
      result = isOrdinalType(decl.body, allowEnumWithHoles)
  of TagLit:
    case typ.typeKind
    of IntT, UIntT, CharT, BoolT, RangetypeT:
      result = true
    of InvokeT:
      # check base type
      var base = typ
      inc base # skip invoke tag
      result = isOrdinalType(base, allowEnumWithHoles)
    else:
      result = false
  else:
    result = false

proc firstOrd*(c: var SemContext; typ: TypeCursor): xint =
  case typ.kind
  of Symbol:
    let s = tryLoadSym(typ.symId)
    if s.status != LacksNothing:
      result = createNaN()
      return
    if s.decl.symKind != TypeY:
      result = createNaN()
      return
    let decl = asTypeDecl(s.decl)
    case decl.body.typeKind
    of EnumT, HoleyEnumT, AnumT:
      let edecl = asEnumDecl(decl.body)
      var field = edecl.body
      inc field, SkipTag         # past (enum/onum/anum
      skip field, SkipType       # baseType
      if edecl.kind == AnumT:
        skip field, AnyType      # owner type sym
      var firstVal = asLocal(field).val
      inc firstVal # skip tuple tag
      case firstVal.kind
      of IntLit:
        result = createXint firstVal.intVal
      of UIntLit:
        result = createXint firstVal.uintVal
      else:
        # enum field with non int/uint value?
        result = createNaN()
    of DistinctT:
      # check base type
      var baseType = decl.body
      inc baseType # skip distinct tag
      result = firstOrd(c, baseType)
    else:
      result = firstOrd(c, decl.body)
  of TagLit:
    case typ.typeKind
    of IntT:
      var bits = typ
      inc bits # skip int tag
      case typebits(c.g.config, bits.load)
      of 8: result = createXint low(int8).int64
      of 16: result = createXint low(int16).int64
      of 32: result = createXint low(int32).int64
      of 64: result = createXint low(int64)
      else: result = createNaN()
    of UIntT, CharT, BoolT:
      result = zero()
    of RangetypeT:
      var first = typ
      inc first # tag
      skip first # base type
      case first.kind
      of IntLit:
        result = createXint first.intVal
      of UIntLit:
        result = createXint first.uintVal
      else:
        result = createNaN()
    of InvokeT:
      # check base type
      var base = typ
      inc base # skip invoke tag
      result = firstOrd(c, base)
    else:
      result = createNaN()
  else:
    result = createNaN()

proc lastOrd*(c: var SemContext; typ: TypeCursor): xint =
  case typ.kind
  of Symbol:
    let s = tryLoadSym(typ.symId)
    if s.status != LacksNothing:
      result = createNaN()
      return
    if s.decl.symKind != TypeY:
      result = createNaN()
      return
    let decl = asTypeDecl(s.decl)
    case decl.body.typeKind
    of EnumT, HoleyEnumT, AnumT:
      let edecl = asEnumDecl(decl.body)
      var field = edecl.body
      var last = field  # placeholder; reset inside `into`
      field.into:
        skip field, SkipType
        if edecl.kind == AnumT:
          skip field, AnyType
        last = field
        while field.hasMore:
          if field.substructureKind == EfldU:
            last = field
          skip field
      var lastVal = asLocal(last).val
      inc lastVal # skip tuple tag
      case lastVal.kind
      of IntLit:
        result = createXint lastVal.intVal
      of UIntLit:
        result = createXint lastVal.uintVal
      else:
        # enum field with non int/uint value?
        result = createNaN()
    of DistinctT:
      # check base type
      var baseType = decl.body
      inc baseType # skip distinct tag
      result = lastOrd(c, baseType)
    else:
      result = lastOrd(c, decl.body)
  of TagLit:
    case typ.typeKind
    of IntT:
      var bits = typ
      inc bits # skip int tag
      case typebits(c.g.config, bits.load)
      of 8: result = createXint high(int8).int64
      of 16: result = createXint high(int16).int64
      of 32: result = createXint high(int32).int64
      of 64: result = createXint high(int64)
      else: result = createNaN()
    of UIntT, CharT:
      var bits = typ
      inc bits # skip int tag
      case typebits(c.g.config, bits.load)
      of 8: result = createXint high(uint8).uint64
      of 16: result = createXint high(uint16).uint64
      of 32: result = createXint high(uint32).uint64
      of 64: result = createXint high(uint64)
      else: result = createNaN()
    of RangetypeT:
      var last = typ
      inc last # tag
      skip last # base type
      skip last # first
      case last.kind
      of IntLit:
        result = createXint last.intVal
      of UIntLit:
        result = createXint last.uintVal
      else:
        result = createNaN()
    of BoolT:
      result = createXint 1.uint64
    of InvokeT:
      # check base type
      var base = typ
      inc base # skip invoke tag
      result = lastOrd(c, base)
    else:
      result = createNaN()
  else:
    result = createNaN()

proc lengthOrd*(c: var SemContext; typ: TypeCursor): xint =
  let first = firstOrd(c, typ)
  if first.isNaN: return first
  let last = lastOrd(c, typ)
  if last.isNaN: return last
  result = last - first + createXint(1.uint64)

proc containsGenericParamsAux(n: var TypeCursor): bool =
  ## Advances `n` past the subtree when the answer is `false`; on `true`
  ## the search stops immediately and `n` is left mid-subtree (every
  ## caller early-outs and abandons the cursor).
  case n.kind
  of Symbol:
    let res = tryLoadSym(n.symId)
    if res.status == LacksNothing:
      case res.decl.tagEnum
      of TypevarTagId, StaticTypevarTagId:
        return true
      of ConstTagId:
        # a `const` in a generic body whose value mentions a type parameter
        # stays unevaluated until instantiation (`semConstExpr`)
        var val = asLocal(res.decl).val
        if containsGenericParamsAux(val): return true
      else: discard
    inc n
  of TagLit:
    # `semInstantiationInfo` leaves this node only in a template's own body.
    # Its value is the call site, so like a type parameter's it is not known
    # before the expansion, which checks the body again.
    if n.exprKind == InstantiationinfoX: return true
    n.loopInto:
      if containsGenericParamsAux(n): return true
  else:
    inc n
  return false

func typeValueExpr*(n: Cursor): Cursor =
  ## In a static type slot, a template expansion is emitted as `(expr … value)`.
  ## Peel to `value` when present; otherwise return `n` unchanged.
  result = n
  if n.exprKind != ExprX: return
  var e = n
  inc e
  while e.hasMore and not isLastSon(e):
    skip e
  if e.hasMore:
    result = e

func isPureTypeValueExpr*(n: Cursor): bool =
  ## True when `n` is an `(expr …)` whose prefix statements are only empty
  ## `(stmts)` nodes — the shape produced by expanding a single-expression
  ## template in a type context.
  if n.exprKind != ExprX: return true
  var e = n
  inc e
  while e.hasMore and not isLastSon(e):
    if e.stmtKind == StmtsS:
      var probe = e
      probe.peekInto:
        if probe.hasMore: return false
    else:
      return false
    skip e
  result = e.hasMore

proc containsGenericParams*(n: TypeCursor): bool =
  var n = n
  if n.exprKind == ExprX and isPureTypeValueExpr(n):
    n = typeValueExpr(n)
  result = containsGenericParamsAux(n)

proc nominalRoot*(t: TypeCursor; allowTypevar = false; skipPtrs = false): SymId =
  result = SymId(0)
  var t = t
  var ptrs = 1
  while true:
    case t.kind
    of Symbol:
      let res = tryLoadSym(t.symId)
      assert res.status == LacksNothing
      if res.decl.symKind == TypeY:
        let decl = asTypeDecl(res.decl)
        if decl.typevars.typeKind == InvokeT:
          var root = decl.typevars
          inc root
          assert root.isSymbol
          return root.symId
        else:
          return t.symId
      elif allowTypevar and res.decl.symKind == TypevarY:
        return t.symId
      else:
        break
    of TagLit:
      case t.typeKind
      of MutT, OutT, LentT, SinkT, StaticT, TypedescT:
        inc t
      of InvokeT:
        inc t
      of RefT, PtrT:
        if skipPtrs and ptrs > 0:
          inc t
          dec ptrs
        else:
          break
      else:
        break
    else:
      break

proc getClass*(t: TypeCursor): SymId =
  # similar to nominalRoot but preserves instances
  result = SymId(0)
  var t = t
  var ptrs = 1
  while true:
    case t.kind
    of Symbol:
      let res = tryLoadSym(t.symId)
      assert res.status == LacksNothing
      if res.decl.symKind == TypeY:
        # includes instance case
        return t.symId
      else:
        # ignore typevar case
        break
    of TagLit:
      case t.typeKind
      of MutT, OutT, LentT, SinkT, StaticT, TypedescT:
        inc t
      of InvokeT:
        inc t
      of RefT, PtrT:
        if ptrs > 0:
          inc t
          dec ptrs
        else:
          break
      else:
        break
    else:
      break

proc skipTypeInstSym*(s: SymId): SymId =
  # if `s` is a generic instantiation, return the generic base sym, otherwise return itself
  let res = tryLoadSym(s)
  if res.status == LacksNothing and res.decl.symKind == TypeY:
    let decl = asTypeDecl(res.decl)
    if decl.typevars.typeKind == InvokeT:
      var base = decl.typevars
      inc base
      result = base.symId
    else:
      # generic base or not generic
      result = s
  else:
    result = s

proc typeHasPragma*(n: Cursor; pragma: NimonyPragma; bodyKindRestriction = NoType): bool =
  var counter = 20
  var n = n
  while counter > 0 and n.isSymbol:
    dec counter
    let res = tryLoadSym(n.symId)
    assert res.status == LacksNothing
    let impl = asTypeDecl(res.decl)
    if impl.kind == TypeY:
      if bodyKindRestriction != NoType and impl.body.typeKind != bodyKindRestriction:
        return false
      if hasPragma(impl.pragmas, pragma):
        return true
      # Might be an alias, so traverse this one here:
      if impl.body.isSymbol:
        n = impl.body
      else:
        break
  return false

proc carriesViews*(n: Cursor): bool
proc isViewRef*(n: Cursor): bool
proc isSeqOfInlineViews*(n: Cursor): bool

proc isViewType*(n: Cursor): bool =
  ## A type that borrows: a `.view` type, a nominal type that holds a view by
  ## value (`.hasView`), an alias of one, or a tuple or array that holds one by
  ## value. Sem gives a nominal type that holds a view the `.hasView` pragma
  ## (see `semdecls.markHasView`), so only the structural types, which
  ## cannot carry one, are walked here (#3251). Whether a `var` of the type is
  ## the view itself is a different question: see `varIsTheView`.
  case n.typeKind
  of TupleT:
    result = false
    var f = sub(n)
    while f.hasMore and not result:
      # A lent or var field stores a reference to caller storage. Passing
      # its owner by value would leave an inline element in the callee.
      let field = getTupleFieldType(f)
      result = field.typeKind in {LentT, MutT, OutT} or isViewType(field) or
        isSeqOfInlineViews(field)
      skip f
  of ArrayT:
    result = isViewType(n.childCursor) or isSeqOfInlineViews(n.childCursor)
  else:
    result = false
    var counter = 20
    var n = n
    while counter > 0 and n.isSymbol:
      dec counter
      let res = tryLoadSym(n.symId)
      if res.status != LacksNothing or res.decl.symKind != TypeY: break
      let impl = asTypeDecl(res.decl)
      if hasPragma(impl.pragmas, ViewP) or hasPragma(impl.pragmas, HasViewP):
        return true
      # an alias, possibly of a tuple or an array:
      if impl.body.isSymbol:
        n = impl.body
      elif impl.body.typeKind in {TupleT, ArrayT} and not impl.isGeneric:
        return isViewType(impl.body)
      else:
        break

proc holdsPointer(n: Cursor; seen: var HashSet[SymId]): bool =
  case n.typeKind
  of PtrT, RefT, PointerT:
    result = true
  of ArrayT, DistinctT:
    result = holdsPointer(n.childCursor, seen)
  of TupleT:
    result = false
    var f = sub(n)
    while f.hasMore and not result:
      result = holdsPointer(getTupleFieldType(f), seen)
      skip f
  else:
    result = false
    if n.isSymbol:
      if isStringType(n) or seen.containsOrIncl(n.symId): return false
      let res = tryLoadSym(n.symId)
      if res.status != LacksNothing or res.decl.symKind != TypeY: return false
      let decl = asTypeDecl(res.decl)
      if decl.typevars.typeKind == InvokeT:
        var arg = decl.typevars.childCursor
        if arg.isSymbol and arg.symId == pool.symId(SeqHeadName):
          skip arg
          return holdsPointer(arg, seen)
      result = holdsPointer(decl.body, seen)
    elif n.isTagLit:
      # an object: its parent, its fields and the parts of a `case`
      var f = sub(n)
      while f.hasMore and not result:
        if f.substructureKind == FldU:
          result = holdsPointer(asLocal(f).typ, seen)
        else:
          result = holdsPointer(f, seen)
        skip f

proc holdsPointer*(n: Cursor): bool =
  ## Is there a `ptr` or `ref` in `n`? The storage that a `seq` or a `string`
  ## owns does not count.
  var seen = initHashSet[SymId]()
  result = holdsPointer(n, seen)

proc matchesContainer(n: Cursor; head: SymId; includeOpenArray: bool;
                      elem: var Cursor): bool =
  result = false
  var counter = 20
  var n = n
  while counter > 0:
    dec counter
    if n.typeKind == InvokeT:
      n = n.childCursor
      elem = n
      skip elem # head
    if not n.isSymbol: break
    if n.symId == head or (includeOpenArray and n.symId == pool.symId(OpenArrayHeadName)):
      return true
    else:
      let res = tryLoadSym(n.symId)
      if res.status != LacksNothing or res.decl.symKind != TypeY: break
      let decl = asTypeDecl(res.decl)
      if decl.typevars.typeKind == InvokeT:
        n = decl.typevars # keep the element type of an instance
      else:
        n = decl.body # an alias, if a symbol

proc systemInstanceName*(decl: Cursor): string =
  ## Recognize compiler instantiations by their original system declaration.
  if not isRoutine(decl.symKind): return ""
  let origin = asRoutine(decl, SkipInclBody).typevars
  if origin.typeKind != AtT or not origin.childCursor.isSymbol: return ""
  let s = origin.childCursor.symId
  if pool.symModule(s) != SystemModuleSuffix: return ""
  result = pool.symBasename(s)

proc isArrayView*(n: Cursor; mutableOnly = false; viewElementsOnly = false): bool =
  var elem = default(Cursor)
  result = matchesContainer(n, pool.symId(MutOpenArrayHeadName), not mutableOnly, elem) and
    (not viewElementsOnly or (not cursorIsNil(elem) and elem.hasMore and carriesViews(elem)))

proc isSeqContainer*(n: Cursor): bool =
  var elem = default(Cursor)
  result = matchesContainer(n, pool.symId(SeqHeadName), false, elem)

proc seqViewElement(n: Cursor): Cursor =
  # Like tuples and arrays, the elements of an owning sequence may
  # themselves be sequences holding view descriptors.
  var elem = default(Cursor)
  if matchesContainer(n, pool.symId(SeqHeadName), false, elem) and
      not cursorIsNil(elem) and elem.hasMore and (carriesViews(elem) or isViewRef(elem)):
    return elem
  result = default(Cursor)

proc isSeqOfViews*(n: Cursor): bool =
  ## A seq owns its allocation even when its elements carry borrows.
  ## Keep this separate from the view type and parameter passing rules.
  result = not cursorIsNil(seqViewElement(n))

proc isSeqOfInlineViews*(n: Cursor): bool =
  ## Like `isSeqOfViews`, but does not follow a ref. The body of its object
  ## need not be known yet when a type is declared.
  var elem = default(Cursor)
  result = matchesContainer(n, pool.symId(SeqHeadName), false, elem) and
    not cursorIsNil(elem) and elem.hasMore and
    (isViewType(elem) or isSeqOfInlineViews(elem))

proc reachesView(n: Cursor; visited: var HashSet[SymId]; viaRef = false): bool =
  ## Does a value of type `n` hold a view, or a ref that leads to one? The
  ## elements of a seq count as part of the value. `viaRef`: only the latter.
  if not viaRef and isViewType(n): return true
  var elem = default(Cursor)
  if matchesContainer(n, pool.symId(SeqHeadName), false, elem):
    return not cursorIsNil(elem) and elem.hasMore and reachesView(elem, visited, viaRef)
  result = false
  if n.isSymbol:
    if visited.containsOrIncl(n.symId): return false
    let res = tryLoadSym(n.symId)
    if res.status == LacksNothing and res.decl.symKind == TypeY:
      let decl = asTypeDecl(res.decl)
      result = not decl.isGeneric and reachesView(decl.body, visited, viaRef)
  else:
    case n.typeKind
    of RefT:
      result = if viaRef: isViewRef(n) else: reachesView(n.childCursor, visited)
    of DistinctT, ArrayT:
      result = reachesView(n.childCursor, visited, viaRef)
    of TupleT:
      var f = sub(n)
      while f.hasMore and not result:
        result = reachesView(getTupleFieldType(f), visited, viaRef)
        skip f
    of ObjectT:
      var f = sub(n)
      result = not f.isDotToken and reachesView(f, visited, viaRef) # the base object
      skip f
      var fields = initObjFieldIter()
      while not result and nextField(fields, f):
        result = reachesView(asLocal(f).typ, visited, viaRef)
        skip f
    else: discard

proc carriesViews*(n: Cursor): bool =
  ## A copy of such a value holds the same borrows. A tuple or array can
  ## hold a seq of views just as an object can. The seq itself still owns its
  ## allocation. For a ref see `isViewRef`.
  result = isViewType(n)
  if not result and n.typeKind != RefT:
    var visited = initHashSet[SymId]()
    result = reachesView(n, visited)

proc isViewRef*(n: Cursor): bool =
  ## Copying a ref to a holder keeps its descriptors alive, but does
  ## not extend the lifetime of the storage those descriptors point to.
  result = false
  if n.typeKind == RefT:
    var visited = initHashSet[SymId]()
    result = reachesView(n.childCursor, visited)

proc sharesViews*(typ: Cursor): bool =
  ## Two copies of such a value lead to the same object, so a view stored
  ## through one of them is seen through the other.
  var visited = initHashSet[SymId]()
  result = reachesView(skipModifierAndOwned(typ), visited, viaRef = true)

proc ownsViews*(n: Cursor): bool =
  ## A value that owns what it consists of, such as a seq of views or an
  ## object with a ref to a view holder. It is no view itself, so it is
  ## passed and moved like any other value.
  result = carriesViews(n) and not isViewType(n)

proc borrowsByValue*(typ: Cursor): bool =
  ## Copying a descriptor does not copy the referenced storage.
  let value = skipModifier(typ)
  typ.typeKind == VarargsT or carriesViews(value) or isViewRef(value)

proc borrowsFrameParam*(typ: Cursor): bool =
  ## A delayed call or an iterator value can retain a parameter after
  ## its caller returns. Even a sink parameter can contain a view.
  typ.typeKind in {MutT, OutT, LentT} or borrowsByValue(typ)

proc isMutOpenArray*(n: Cursor): bool =
  ## Is `n` a `MutOpenArray[T]`, or an alias of one? It points to writable
  ## storage: what it views can be written no matter what holds it, like the
  ## target of a `ptr`.
  result = isArrayView(n, mutableOnly = true)

proc varIsTheView*(n: Cursor): bool =
  ## Is `n` a `.view` type (or an alias of one), like `openArray[T]`? A `var`
  ## of such a type is the view itself, not a pointer to it: the view cannot
  ## be replaced or resized through the `var`, only the locations it refers to
  ## can be written. A type that merely holds a view (`.hasView`), and a tuple
  ## or array that does, is no such type: a `var` of it is an ordinary
  ## pointer, so its other fields can be written.
  result = false
  var counter = 20
  var n = n
  while counter > 0 and n.isSymbol:
    dec counter
    let res = tryLoadSym(n.symId)
    if res.status != LacksNothing or res.decl.symKind != TypeY: break
    let impl = asTypeDecl(res.decl)
    if hasPragma(impl.pragmas, ViewP): return true
    n = impl.body # an alias, if a symbol

proc toTypeImpl*(n: Cursor): Cursor

proc descriptorElement(n: Cursor): Cursor =
  ## An array or a seq can store a copy of a descriptor. Do not cross
  ## objects or tuples: another field may own the storage it points to.
  result = seqViewElement(n)
  if cursorIsNil(result):
    let t = toTypeImpl(n)
    if t.typeKind == ArrayT: result = t.childCursor

proc arrayDescriptor(n: Cursor): Cursor =
  ## Stop at the descriptor, including when it views other descriptors.
  result = n
  while not cursorIsNil(result) and not isArrayView(result):
    result = descriptorElement(result)

proc copiesArrayDescriptor*(collection, elem: Cursor): bool =
  ## Copying an openArray descriptor keeps its referent, not the slot
  ## that held it. A view of the slots themselves has a different type.
  let source = arrayDescriptor(descriptorElement(collection))
  if cursorIsNil(source): return false
  let target = arrayDescriptor(elem)
  if cursorIsNil(target): return false
  if sameTrees(source, target): return true
  # A read-only conversion of a MutOpenArray still points into the
  # same storage. A view of the slots has a different element type.
  var src, dst = default(Cursor)
  result = matchesContainer(source, pool.symId(MutOpenArrayHeadName), false, src) and
    matchesContainer(target, pool.symId(OpenArrayHeadName), false, dst) and
    not cursorIsNil(src) and not cursorIsNil(dst) and src.hasMore and dst.hasMore and
    sameTrees(src, dst)

proc canBackSeqViews*(param, ret: Cursor): bool =
  ## An element of the returned seq can view storage inside the first
  ## argument. A sink gives up that storage, a view only passes it on,
  ## and a scalar like the size in newSeqOf(size, v) owns no elements.
  if param.typeKind in {SinkT, StaticT}: return false
  let t = skipModifier(param)
  let elem = seqViewElement(ret)
  if not cursorIsNil(elem) and copiesArrayDescriptor(t, elem): return false
  result = (t.isSymbol or t.typeKind in {ArrayT, TupleT, ObjectT, DistinctT, InvokeT}) and
    not varIsTheView(t)

proc resultSources*(params: Cursor): Cursor =
  ## Sem records zero-based formal positions. A bare `.establishesBorrow.`
  ## and an unannotated signature keep the ordinary first-parameter rule.
  if not params.isParamsTag: return default(Cursor)
  var pragmas = params
  skip pragmas
  skip pragmas
  # `extractPragma` returns an unbounded cursor. Limit this cursor to
  # the source list, excluding any subsequent pragmas on the routine.
  if pragmas.substructureKind == PragmasU:
    var p = sub(pragmas)
    while p.hasMore:
      if p.pragmaKind == EstablishesBorrowP:
        let sources = sub(p)
        if sources.hasMore and sources.kind == IntLit: return sources
        break
      skip p
  result = default(Cursor)

proc isResultSource*(sources: Cursor; position: int): bool =
  if cursorIsNil(sources): return position == 0
  var n = sources
  while n.hasMore:
    if n.kind == IntLit and n.intVal == position: return true
    skip n
  result = false

proc sameResultSources*(formal, actual: Cursor): bool =
  ## A procedure value must preserve its source contract. Parameter names
  ## and the order of alternative sources are immaterial, positions are not.
  let f = resultSources(formal)
  let a = resultSources(actual)
  if cursorIsNil(f) or cursorIsNil(a):
    return cursorIsNil(f) and cursorIsNil(a)
  var x = f
  var y = a
  while x.hasMore and y.hasMore:
    if not isResultSource(a, int(x.intVal)): return false
    skip x
    skip y
  # Source declarations cannot contain duplicates.
  result = not x.hasMore and not y.hasMore

proc primarySource*(params: Cursor; first: Cursor): Cursor =
  ## A scalar location always has one source. For a read-only view with
  ## several possible sources, use borrowsCarriedBy to collect them all.
  result = first
  let sources = resultSources(params)
  if not cursorIsNil(sources):
    for i in 0 ..< int(sources.intVal):
      if not result.hasMore: break
      skip result

proc firstParamPassedByRef*(params: Cursor): bool =
  ## A routine whose result is a `var T`, a `lent T` or a view (`openArray`, a
  ## `.view` object) hands out a location derived from its first parameter
  ## ("Var return type" in the spec). When that parameter is passed by value
  ## the location would be the callee's copy — a short `string` keeps its
  ## characters inline — and dangle once the callee returns (#2837), and a
  ## write through a `var T` would never reach the caller. So such a parameter
  ## is passed by reference, exactly as if it were `{.byref.}` (which
  ## `system.toOpenArray` spells out by hand). A first parameter of a view
  ## type keeps the classical by-size passing all value parameters get (#3187).
  ## A holder can own storage alongside its views, e.g. an inline array.
  ## Returning a view of that array needs the caller's holder. The same goes
  ## for a view of an array of descriptors.
  ## `params` is the `(params …)` of a routine or proc type; its return type
  ## follows it. Every pass that decides how a parameter of a call is passed
  ## has to ask this, or the callee and its callers disagree on the calling
  ## convention. An inline iterator is no call: `iterinliner` binds its
  ## parameters itself.
  var ret = params
  skip ret
  var p = params
  p = sub(p)
  # A heap object can retain a descriptor into a by-value argument.
  let returnsView = ret.typeKind in {MutT, LentT} or isViewType(ret) or isViewRef(ret)
  if p.hasMore and (returnsView or ownsViews(ret)):
    let t = takeLocal(p, SkipFinalParRi).typ
    if not returnsView and not canBackSeqViews(t, ret): return false
    # Nothing to fix for a parameter that already is an address (`var`,
    # `lent`, `ptr`, `ref`), that the callee owns (`sink`), that has no
    # runtime existence, or that is a view.
    result = t.typeKind notin {SinkT, MutT, OutT, LentT, PtrT, RefT, VarargsT,
                               TypekindT, UntypedT, TypedT, TypedescT, StaticT} and
             not varIsTheView(t)
  else:
    result = false

func isVoidType*(t: Cursor): bool {.inline.} =
  t.isDotToken or t.typeKind == VoidT

proc typeImpl*(s: SymId): Cursor =
  let res = tryLoadSym(s)
  assert res.status == LacksNothing
  result = res.decl
  assert result.stmtKind == TypeS
  inc result # skip TagLit
  for i in 1..4:
    skip(result) # name, export marker, pragmas, generic parameter

proc objtypeImpl*(s: SymId): Cursor =
  result = typeImpl(s)
  let k = typeKind result
  if k in {RefT, PtrT}:
    inc result

iterator inheritanceChain*(s: SymId): SymId {.sideEffect.} =
  var objbody = objtypeImpl(s)
  while true:
    let od = asObjectDecl(objbody)
    if od.kind == ObjectT:
      var parent = od.parentType
      if parent.typeKind in {RefT, PtrT}:
        inc parent
      if parent.typeKind == InvokeT:
        inc parent
      if parent.isSymbol:
        let ps = parent.symId
        yield ps
        objbody = objtypeImpl(ps)
      else:
        break
    else:
      break

proc isInheritable*(n: Cursor; skipPtrs = false): bool =
  var n = n
  if skipPtrs and n.typeKind in {RefT, PtrT}:
    inc n
  if typeHasPragma(n, FinalP, ObjectT): return false
  if n.isSymbol:
    if typeHasPragma(n, InheritableP, ObjectT): return true
    for parent in inheritanceChain(n.symId):
      # well it has a parent and is not final so it is inheritable:
      return true
  return false

type
  RaisesFamily* = enum
    NotRaisable   ## neither `ErrorCode` nor a `ref` object type
    CodeRaises    ## `ErrorCode`: the code travels in the result's error slot
    RefRaises     ## a `ref` object: the slot says `Failure`, `exc` holds it
    RefLacksRtti  ## a `ref` to an object without RTTI: `except` cannot test it
    UnknownRaises ## a type variable or an unresolvable symbol: judged later

proc hasRtti*(s: SymId): bool

proc raisesFamily*(t: Cursor): RaisesFamily =
  ## What `.raises: T` and `except T` may name. Nothing translates one kind
  ## into the other, so the family is also what a raise and the handler or
  ## routine it reaches have to agree on.
  var t = t
  var refSeen = false
  var objSym = NoSymId # the type whose declaration holds the object
  for _ in 0 ..< 20:
    if t.isSymbol:
      if not refSeen and t.symId == pool.symId(ErrorCodeName): return CodeRaises
      let res = tryLoadSym(t.symId)
      if res.status != LacksNothing or res.decl.stmtKind != TypeS:
        return UnknownRaises
      objSym = t.symId
      t = asTypeDecl(res.decl).body
    elif t.typeKind == InvokeT:
      inc t # the generic type it instantiates
    elif t.typeKind == RefT and not refSeen:
      refSeen = true
      inc t
    elif t.typeKind == ObjectT and refSeen:
      # A raised `ref` travels as `ref Exception` and `except T` is an `of`
      # test: both need the object's type header.
      return if objSym != NoSymId and hasRtti(objSym): RefRaises else: RefLacksRtti
    elif t.typeKind == AutoT:
      return UnknownRaises
    else:
      return NotRaisable
  result = UnknownRaises

proc raisesRef*(pragmas: Cursor): bool =
  ## Can a routine with these pragmas leave with a `ref` error in flight in
  ## `exc`? Not when it raises `ErrorCode` (a bare `.raises` does): sem
  ## refuses a `ref` raise that would leave such a routine.
  let value = extractPragma(pragmas, RaisesP)
  result = not cursorIsNil(value) and value.hasMore and
    raisesFamily(value) != CodeRaises

proc isPure*(n: Cursor): bool =
  typeHasPragma(n, PureP)

proc isFinal*(n: Cursor): bool =
  var n = n
  if n.typeKind in {RefT, PtrT}: inc n
  result = typeHasPragma(n, FinalP, ObjectT)

proc hasRtti*(s: SymId): bool =
  if pool.symString(s).startsWith("`t.0.IAref"):
    # This `startsWith` is a minor hack but we know that types of this
    # internal name only have a refcount and a payload, hence no RTTI
    return false
  var root = s
  for r in inheritanceChain(s):
    root = r

  let res = tryLoadSym(root)
  assert res.status == LacksNothing
  var n = res.decl
  assert n.stmtKind == TypeS
  inc n # skip TagLit
  skip n, SkipName # name
  skip n, SkipExport # export marker
  skip n, SkipGenParams # type vars
  result = hasPragma(n, InheritableP) and not hasPragma(n, PureP)

proc hasRtti*(pragmas: Cursor): bool =
  hasPragma(pragmas, InheritableP) and not hasPragma(pragmas, PureP)

proc getTypeSection*(s: SymId): TypeDecl =
  let res = tryLoadSym(s)
  assert res.status == LacksNothing, "could not load type declaration: " & pool.symString(s)
  result = asTypeDecl(res.decl)

const
  HookWalkLimit = 50 ## how deep `needsHooks` follows a type

type
  HookWalkKind* = enum CopyMemHooks, WasMovedHooks
  HookWalk* = object
    kind*: HookWalkKind
    trivialTypes: Table[SymId, int]
      ## A named type that needs no hooks, and how many levels below its own
      ## the walk of it went.
    deepest: int ## the deepest level the walk has reached

proc hasRelevantHook(c: SemContext; sym: SymId; kind: HookWalkKind): bool =
  let hooks = hooksOf(c, sym)
  if kind == WasMovedHooks: return hooks.a[attachedWasMoved] != NoSymId
  for op in low(AttachedOp)..high(AttachedOp):
    if hooks.a[op] != NoSymId: return true
  result = false

proc needsHooks*(walk: var HookWalk; c: SemContext; typ: TypeCursor; depth = 0): bool =
  ## `supportsCopyMem` must see *any* hook, including a lone `=copy` (#3090).
  ## Module startup asks only about `=wasMoved`, including the one the lifter
  ## synthesizes to set an object's RTTI. Errs on the side of yes: a shape
  ## that is not known to be plain data counts, and so does a type that is
  ## nested deeper than `HookWalkLimit`.
  ## `walk` remembers the named types that need no hooks, for as long as no
  ## hook is registered: one `supportsCopyMem`, or the globals of a checked
  ## module. A remembered type answers what walking it again would.
  if depth > HookWalkLimit: return true
  walk.deepest = max(walk.deepest, depth)
  case typ.kind
  of Symbol:
    let sym = typ.symId
    let below = walk.trivialTypes.getOrDefault(sym, -1)
    if below >= 0:
      # no hooks in it; from here its walk can still get too deep
      walk.deepest = max(walk.deepest, depth + below)
      return depth + below > HookWalkLimit
    let origin = skipTypeInstSym(sym)
    if hasRelevantHook(c, sym, walk.kind) or
        (origin != sym and hasRelevantHook(c, origin, walk.kind)): return true
    let res = tryLoadSym(sym)
    if res.status != LacksNothing or res.decl.symKind != TypeY: return true
    let decl = asTypeDecl(res.decl)
    if decl.isGeneric: return true
    if walk.kind == WasMovedHooks and hasRtti(decl.pragmas): return true
    let before = walk.deepest
    walk.deepest = depth
    result = walk.needsHooks(c, decl.body, depth + 1)
    if not result: walk.trivialTypes[sym] = walk.deepest - depth
    walk.deepest = max(walk.deepest, before)
  of TagLit:
    case typ.typeKind
    of IntT, UIntT, FloatT, BoolT, CharT, PtrT, MutT, OutT, LentT, SetT,
       EnumT, HoleyEnumT, AnumT, VoidT, CstringT, PointerT, OrdinalT,
       UarrayT, RangetypeT:
      result = false
    of RoutineTypes:
      result = procHasPragma(typ, ClosureP)
    of RefT, OwnedT:
      result = true
    of SinkT, ArrayT, DistinctT:
      result = walk.needsHooks(c, typ.childCursor, depth + 1)
    of ObjectT:
      var fields = sub(typ)
      if not fields.isDotToken:
        # Only supportsCopyMem counts a ref-spelled base as a ref.
        if walk.kind == CopyMemHooks and fields.typeKind == RefT: return true
        if walk.needsHooks(c, inheritedObjectType(fields), depth + 1): return true
      skip fields
      var iter = initObjFieldIter()
      result = false
      while nextField(iter, fields):
        let field = takeLocal(fields, SkipFinalParRi)
        if not hasPragma(field.pragmas, CursorP) and walk.needsHooks(c, field.typ, depth + 1):
          return true
    of TupleT:
      var field = sub(typ)
      result = false
      while field.hasMore:
        if walk.needsHooks(c, getTupleFieldType(field), depth + 1): return true
        skip field
    else:
      result = true
  else:
    result = true

proc distinctBase*(n: TypeCursor; isDistinct: var bool): TypeCursor =
  ## The type a `distinct` chain (through aliases) is based on. A named base
  ## stays its symbol, so the result can be emitted as a type.
  # XXX Consider generic types here and construct `DistinctType[Params...]` for these!
  result = n
  var i = 0
  while i < 10:
    result = skipModifier(result)
    if not result.isSymbol: break
    let section = getTypeSection(result.symId)
    if section.kind != TypeY: break
    var body = section.body
    if body.typeKind == DistinctT:
      isDistinct = true
      inc body
    elif not body.isSymbol:
      break
    result = body
    inc i

proc skipDistinct*(n: TypeCursor; isDistinct: var bool): TypeCursor =
  ## Like `distinctBase`, but a named base other than an object is replaced
  ## by its body (an enum's `(enum ...)`), for comparing type kinds.
  result = distinctBase(n, isDistinct)
  if result.isSymbol:
    let section = getTypeSection(result.symId)
    if section.kind == TypeY and section.body.typeKind != ObjectT:
      result = section.body

func isAtomTypeclass(n: TypeCursor): bool {.inline.} =
  var n = n
  while n.typeKind == NotT: # reordering produces only 1 layer
    inc n
  result = n.typeKind notin {AndT, OrT}

func isMinterm(n: TypeCursor): bool =
  if n.typeKind == AndT:
    result = true
    var n = n
    n.peekInto:
      while n.hasMore:
        result = isMinterm(n)
        if not result: break
        skip n
  else:
    result = isAtomTypeclass(n)

func isSumOfProducts*(n: TypeCursor): bool =
  if n.typeKind == OrT:
    result = true
    var n = n
    n.peekInto:
      while n.hasMore:
        result = isSumOfProducts(n)
        if not result: break
        skip n
  else:
    result = isMinterm(n)

proc multiplyMinterms(buf: var TokenBuf; a, b: var TypeCursor) =
  if a.typeKind == AndT:
    # flatten:
    buf.addParLe(a.cursorTagId, a.info)
    a.into:
      while a.hasMore:
        takeTree buf, a
      if b.typeKind == AndT:
        b.into:
          while b.hasMore:
            takeTree buf, b
      else:
        takeTree buf, b
    buf.addParRi()
  else:
    if b.typeKind == AndT:
      buf.addParLe(b.cursorTagId, b.info)
      b.into:
        takeTree buf, a
        while b.hasMore:
          takeTree buf, b
      buf.addParRi()
    else:
      buf.addParLe(AndT, a.info)
      takeTree buf, a
      takeTree buf, b
      buf.addParRi()

proc multiplySums(buf: var TokenBuf; a, b: var TypeCursor) =
  # apply distributive property
  if a.typeKind == OrT:
    copyInto buf, a:
      let bOrig = b
      while a.hasMore:
        b = bOrig
        if b.typeKind == OrT:
          let aOrig = a
          b.into:
            while b.hasMore:
              a = aOrig
              multiplyMinterms(buf, a, b)
        else:
          multiplyMinterms(buf, a, b)
  else:
    if b.typeKind == OrT:
      copyInto buf, b:
        let aOrig = a
        while b.hasMore:
          a = aOrig
          multiplyMinterms(buf, a, b)
    else:
      multiplyMinterms(buf, a, b)

func countProducts(a: TypeCursor): int =
  result = 0
  if a.typeKind == OrT:
    var a = a
    a.into:
      while a.hasMore:
        inc result
        skip a
  else:
    inc result

proc reorderSumOfProducts*(buf: var TokenBuf; n: var TypeCursor; negative = false) =
  var kind = n.typeKind
  if negative:
    # de morgan
    case kind
    of AndT: kind = OrT
    of OrT: kind = AndT
    else: discard
  case kind
  of NotT:
    n.into:
      reorderSumOfProducts(buf, n, not negative)
  of AndT:
    var buf2 = createTokenBuf(32)
    let sumStart = buf.len
    n.into:
      reorderSumOfProducts(buf, n, negative)
      while n.hasMore:
        # move both operands to `buf2` then fold into `buf`:
        for tok in sumStart ..< buf.len: buf2.add buf[tok]
        buf.shrink sumStart
        let bStart = buf2.len
        reorderSumOfProducts(buf2, n, negative)
        var a = beginRead(buf2)
        var b = cursorAt(buf2, bStart)
        if countProducts(a) * countProducts(b) >= 256:
          # bail out
          buf.addParLe(AndT, a.info)
          buf.add buf2
          while n.hasMore:
            if negative:
              buf.addParLe(NotT, n.info)
            takeTree buf, n
            if negative:
              buf.addParRi()
          break
        else:
          multiplySums(buf, a, b)
        buf2.shrink 0
  of OrT:
    # flatten:
    buf.addParLe(OrT, n.info)
    var buf2 = createTokenBuf(16)
    n.into:
      while n.hasMore:
        reorderSumOfProducts(buf2, n, negative)
        var n2 = beginRead(buf2)
        if n2.typeKind == OrT:
          n2.into:
            while n2.hasMore:
              takeTree buf, n2
        else:
          buf.addSubtree n2
        buf2.shrink 0
    buf.addParRi()
  else:
    if negative:
      buf.addParLe(NotT, n.info)
    takeTree buf, n
    if negative:
      buf.addParRi()

proc toTypeImpl*(n: Cursor): Cursor =
  result = n
  var counter = 20
  while counter > 0 and result.isSymbol:
    dec counter
    let sym = tryLoadSym(result.symId)
    if sym.status == LacksNothing:
      var local = asTypeDecl(sym.decl)
      if local.kind == TypeY:
        result = local.body
    else:
      bug "could not load: " & pool.symString(result.symId)

proc isConceptSym*(s: SymId): bool =
  let section = getTypeSection(s)
  result = section.kind == TypeY and section.body.typeKind == ConceptT

func conceptParentsSlot*(body: Cursor): Cursor =
  ## `(concept S0 S1 Parents ...)` — cursor at `Parents` (after two reserved slots).
  result = body
  assert result.typeKind == ConceptT
  inc result
  skip result
  skip result

func isConceptParentInst(p: Cursor): bool {.inline.} =
  p.typeKind == AtT or p.exprKind == AtX

proc conceptParentHeadSym*(p: Cursor): SymId =
  ## Concept symbol named by a parent slot: bare sym or `(at Concept ...)`.
  if p.isSymbol:
    p.symId
  elif isConceptParentInst(p):
    var pt = p
    inc pt
    if pt.isSymbol:
      pt.symId
    else:
      SymId(0)
  else:
    SymId(0)

func conceptParentsWellFormed*(parents: Cursor): bool =
  ## False when parent sem produced an `(err ...)` node or other garbage.
  parents.kind == DotToken or parents.kind == Symbol or
    parents.typeKind == AndT or isConceptParentInst(parents) or parents.exprKind == ParX

func conceptHasParents*(parents: Cursor): bool =
  conceptParentsWellFormed(parents) and not parents.isDotToken

iterator conceptParentSyms*(parents: Cursor): SymId {.sideEffect.} =
  var p = parents
  if p.exprKind == ErrX:
    discard "a refused parent, reported already"
  elif not conceptParentsWellFormed(p):
    bug "illformed concept parents: ", p
  elif p.isDotToken:
    discard
  elif p.isSymbol:
    yield p.symId
  elif isConceptParentInst(p):
    let h = conceptParentHeadSym(p)
    if h != SymId(0):
      yield h
  elif p.typeKind == AndT or p.exprKind == ParX:
    p.into:
      while p.hasMore:
        let h = conceptParentHeadSym(p)
        if h != SymId(0):
          yield h
        skip p

func conceptSelfSlot*(body: Cursor): Cursor =
  result = conceptParentsSlot(body)
  skip result

func conceptStmtsSlot*(body: Cursor): Cursor =
  result = conceptSelfSlot(body)
  skip result

proc conceptExtends*(sub, sup: SymId): bool {.sideEffect.} =
  if sub == SymId(0) or sup == SymId(0):
    return false
  if sub == sup:
    return true
  if not isConceptSym(sub):
    return false
  let parents = conceptParentsSlot(getTypeSection(sub).body)
  if not conceptParentsWellFormed(parents):
    # its parent list was reported already
    return false
  for p in conceptParentSyms(parents):
    if p == sup or conceptExtends(p, sup):
      return true
  false

proc collectConceptHierarchyBodiesImpl(owner: SymId; body: Cursor; result: var seq[(SymId, Cursor)];
                                      visited: var HashSet[SymId]) {.sideEffect.} =
  result.add (owner, body)
  for p in conceptParentSyms(conceptParentsSlot(body)):
    if p notin visited:
      visited.incl p
      collectConceptHierarchyBodiesImpl(p, getTypeSection(p).body, result, visited)

iterator conceptHierarchyBodies*(conceptSym: SymId; body: Cursor): (SymId, Cursor) {.sideEffect.} =
  ## Yields `(declaringConcept, conceptBody)` for `body` and every concept it
  ## inherits from. `declaringConcept` is `conceptSym` for `body` itself, which
  ## may be `SymId(0)` when the caller only has the body at hand.
  var bodies: seq[(SymId, Cursor)] = @[]
  var visited = initHashSet[SymId]()
  if conceptSym != SymId(0):
    visited.incl conceptSym
  collectConceptHierarchyBodiesImpl(conceptSym, body, bodies, visited)
  for b in bodies:
    yield b

iterator conceptHierarchyRoutines*(conceptSym: SymId; body: Cursor): (SymId, Cursor, Cursor) {.sideEffect.} =
  ## Yields `(declaringConcept, conceptBody, requirementRoutine)` from the
  ## hierarchy (deduplicated). A requirement inherited via `concept of` carries
  ## the parent that declares it, not `conceptSym`: it is resolved against the
  ## parent's module, which is where a call would find its implementations.
  for (owner, cbody) in conceptHierarchyBodies(conceptSym, body):
    var ops = conceptStmtsSlot(cbody)
    if ops.stmtKind == StmtsS:
      ops.into StmtsS:
        while ops.hasMore:
          if ops.symKind in RoutineKinds:
            yield (owner, cbody, ops)
          skip ops

when isMainModule:
  when false: # tests sum of products
    proc test(s: string) =
      var typBuf = parseFromBuffer(s, "<invalid>")
      var buf = createTokenBuf(64)
      var typ = beginRead(typBuf)
      echo "input: ", typ
      reorderSumOfProducts(buf, typ)
      echo "output: ", beginRead(buf)
      assert isSumOfProducts(beginRead(buf))

    test "A"
    test "(and A B)"
    test "(and (and A B) (and C D))"
    test "(or A B)"
    test "(or (or A B) (or C D))"
    test "(or (and A B) (and C D))"
    test "(and (or A B) (or C D))"
    test "(not (or (and A B) (and C D)))"
    test "(not (not (or (and A B) (and C D))))"
    test "(not (and (or A B) (or C D)))"
    test "(not (not (and (or A B) (or C D))))"
    test "(and (or A B) (or C D) (or E F))"
