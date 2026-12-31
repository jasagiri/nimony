type
  Missing = proc(a, b: var int): var int from unknown
  Ambiguous = proc(a, b: var int): var int from (a, b)
  ByValue = proc(a, b: int): var int from b
  Closure = proc(a, b: var int): var int from b {.closure.}
  Conflicting = proc(a, b: var int): var int from b {.establishesBorrow: a.}
