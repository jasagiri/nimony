import deps/mresultsources

proc check() =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  block:
    let v = window(a.toOpenArray(), b.toOpenArray(), c.toOpenArray(), true)
    b.add 1
    c.add 2
    discard v.len
  block:
    let v = last(a.toOpenArray(), b.toOpenArray())
    b.add 3
    discard v.len
check()
