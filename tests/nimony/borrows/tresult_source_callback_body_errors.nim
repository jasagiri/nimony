import deps/mindirectsources

proc wrong(f: Accessor[int]; a, b: var int): var int from a =
  result = f(0, a, b)
