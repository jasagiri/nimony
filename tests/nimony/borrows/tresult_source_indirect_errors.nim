proc second(a, b: var int): var int from b =
  result = b

let erased: proc(a, b: var int): var int = second
