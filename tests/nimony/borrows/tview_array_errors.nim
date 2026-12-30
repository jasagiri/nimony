# A dynamic index may select either element. A dynamic write does not
# definitely release any particular element's previous borrow.
proc pick(i: range[0..1]) =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a), toOpenArray(b)]
  let v = views[i]
  views = [toOpenArray([1]), toOpenArray([2])]
  a.add 3
  b.add 4
  discard v.len

proc put(i: range[0..1]) =
  var a = @[1]
  var b = @[2]
  var views = [toOpenArray(a), toOpenArray(a)]
  views[i] = toOpenArray(b)
  let v = views[0]
  views = [toOpenArray([1]), toOpenArray([2])]
  a.add 3
  b.add 4
  discard v.len

pick(1)
put(0)
