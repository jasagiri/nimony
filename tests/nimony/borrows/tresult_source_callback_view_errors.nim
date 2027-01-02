import deps/[mresultsources, mindirectsources]

proc check(f: Selector[int]) =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  let v = f(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), true)
  a.add 0
  b.add 0
  c.add 0
  discard v.len

check(window[int])
