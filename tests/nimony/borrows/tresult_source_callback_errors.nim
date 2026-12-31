import deps/[mresultsources, mindirectsources]

proc wrong(tag: int; a, b: var int): var int from a = result = a
proc implicit(a, b: var int): var int = result = a

type Named = proc(a, b: var int): var int from b

let forged: Named = implicit
let mismatch: Accessor[int] = wrong
let raw = cast[pointer](second[int])

proc drop(f: proc(x, y, z: openArray[int]; first: bool): openArray[int] from y) = discard
drop(window[int])
