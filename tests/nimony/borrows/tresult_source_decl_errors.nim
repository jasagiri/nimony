proc unknown(a, b: var int): var int from absent =
  result = b

proc repeated(a, b: openArray[int]): openArray[int] from (b, b) =
  result = b

proc many(a, b: var int): var int from (a, b) =
  result = b

proc byValue(a, b: int): var int from b =
  result = b

proc unsupported(a, b: var int): var int from b
proc unsupported(a, b: var int): var int from b = result = b
