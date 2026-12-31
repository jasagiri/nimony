# Experimental opt-in source declarations for Nimony. See doc/borrow_sources.md.
# A generated pair implementation follows the compiler's existing first
# argument ABI. No pointer conversion or unchecked borrow is needed.
import std/macros

macro stableBorrowCall*(source, other: untyped): untyped =
  if source.kind notin {nnkIdent, nnkSym} or other.kind notin {nnkIdent, nnkSym}:
    return newTree(nnkError, newEmptyNode(),
      newStrLitNode("borrowFrom requires named variables for direct projections"))
  if source == other:
    return newTree(nnkError, newEmptyNode(), newStrLitNode("borrow arguments must be distinct"))
  result = source

macro borrowFrom*(source, declaration: untyped): untyped =
  ## `{.borrowFrom(b).}` selects a mutable argument. The public template
  ## only accepts variable names for mutable arguments.
  ## `{.borrowFrom((a, b)).}` groups two read-only openArray descriptors.
  ## The backing storage of both arguments must outlive the returned view.
  if declaration.kind != nnkStmtList or declaration.len != 1:
    return newTree(nnkError, newEmptyNode(), newStrLitNode("borrowFrom requires one proc"))
  let d = declaration[0]
  # Nimony's routine tree stores the name, export marker, pattern, type
  # variables, formals, result, pragmas, effects and body as separate nodes.
  if d.kind != nnkProcDef or d.len != 9 or d[0].kind != nnkIdent or
      d[2].kind != nnkEmpty or d[4].kind != nnkFormalParams or
      d[6].len != 0 or d[7].kind != nnkEmpty or d[8].kind != nnkStmtList:
    return newTree(nnkError, newEmptyNode(),
      newStrLitNode("borrowFrom requires a proc body without additional pragmas"))
  let formals = d[4]
  let pair = source.kind == nnkTupleConstr
  if formals.len < 2 or formals.len > 3 or (formals.len == 3 and not pair):
    return newTree(nnkError, newEmptyNode(),
      newStrLitNode("borrowFrom expects two arguments and an optional selector for a view pair"))
  for i in 0 ..< formals.len:
    let p = formals[i]
    if p.kind != nnkIdentDefs or p.len != 5 or p[0].kind != nnkIdent or
        p[1].kind != nnkEmpty or p[2].kind != nnkEmpty or p[4].kind != nnkEmpty:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom expects named parameters without pragmas or defaults"))
  let a = formals[0]
  let b = formals[1]
  if a[0] == b[0]:
    return newTree(nnkError, newEmptyNode(), newStrLitNode("duplicate borrow parameter"))

  let impl = copyNimTree(d)
  impl[0] = ident("borrowSourceImpl" & d[0].strVal)
  impl[1] = newEmptyNode()
  var call = newCall(impl[0])
  if pair:
    if source.len != 2 or source[0] != a[0] or source[1] != b[0]:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom pair must name the first two parameters in order"))
    let view = a[3]
    if view.kind != nnkBracketExpr or view.len != 2 or view[0] != ident("openArray") or
        view != b[3] or view != d[5]:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom pair requires matching openArray parameters and result"))
    # A tuple stores descriptors by value. The borrow checker follows both
    # backing owners through its constructor, including at module boundaries.
    let shape = parseStmt("proc proxy(borrowSourcePair: tuple[left, right: int]) = discard")[0][4]
    shape[0][3][0][1] = view
    shape[0][3][1][1] = view
    for i in 0 ..< formals.len:
      if formals[i][0] == shape[0][0]:
        return newTree(nnkError, newEmptyNode(), newStrLitNode("reserved name: borrowSourcePair"))
    let body = parseStmt("let lhs = borrowSourcePair.left; let rhs = borrowSourcePair.right")
    body[0][0] = a[0]
    body[1][0] = b[0]
    for i in 0 ..< d[8].len: body.add d[8][i]
    call.add newTree(nnkTupleConstr, a[0], b[0])
    if formals.len == 3:
      shape.add formals[2]
      call.add formals[2][0]
    impl[4] = shape
    impl[8] = body
  else:
    if source.kind != nnkIdent or (source != a[0] and source != b[0]):
      return newTree(nnkError, newEmptyNode(), newStrLitNode("unknown borrowFrom parameter"))
    if a[3].kind != nnkVarTy or b[3].kind != nnkVarTy or d[5].kind != nnkVarTy:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom requires two var parameters and a var result"))
    let body = d[8]
    if body.len != 1 or body[0].kind != nnkAsgn or body[0].len != 2 or
        body[0][0] != ident("result") or body[0][1] != source:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom var body must directly assign the declared parameter to result"))
    let origin = if source == a[0]: a else: b
    let other = if source == a[0]: b else: a
    if origin[3] != d[5]:
      return newTree(nnkError, newEmptyNode(),
        newStrLitNode("borrowFrom requires the source and result types to match"))
    call = newCall("stableBorrowCall", source, other[0])

  # An expression template keeps a var result assignable. A block expression
  # here would copy the selected element and lose the caller's location.
  let wrapper = parseStmt("template proxy(): untyped {.untyped.} = x")[0]
  wrapper[0] = d[0]
  wrapper[1] = d[1]
  wrapper[3] = d[3]
  wrapper[4] = formals
  wrapper[8] = newStmtList(call)
  if pair: result = newStmtList(impl, wrapper)
  else: result = newStmtList(wrapper)
