import deps/mresultsources

proc localSecond(a, b: var int): var int from b =
  result = b

let erased: proc(a, b: var int): var int = localSecond

type Callback = proc(tag: int; a, b: var int): var int
proc consume(callback: Callback) = discard
consume(second[int])
