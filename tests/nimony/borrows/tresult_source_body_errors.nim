proc wrong(a, b: var int): var int from b =
  result = a

proc implicit(a, b: var int): var int =
  result = b

proc selected(a: int; b: var int): var int from b = result = b
proc erasesSource(a, b: var int): var int = result = selected(1, b)
