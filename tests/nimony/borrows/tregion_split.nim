import std/[assertions, borrowregions, syncio]

proc fillBoth(a, b: var MutRegion[int]) =
  for i in 0 ..< a.len: a[i] = i + 1
  for i in 0 ..< b.len: b[i] = -1 - i

proc check(n, k: int) =
  var data = newSeq[int](n)
  block:
    var parts = data.splitAtMut(k)
    doAssert parts.left.len == k
    doAssert parts.right.len == n - k
    fillBoth(parts.left, parts.right)
  data.add 42
  for i in 0 ..< k:
    doAssert data[i] == i + 1
  for i in k ..< n:
    doAssert data[i] == k - i - 1
  doAssert data[n] == 42

proc main =
  for n in 0 .. 8:
    for k in 0 .. n:
      check(n, k)

  var arrayData: array[4..6, int] = [1, 2, 3]
  block:
    var cut = arrayData.splitAtMut(1)
    fillBoth(cut.left, cut.right)
  doAssert arrayData[4] == 1
  doAssert arrayData[5] == -1
  doAssert arrayData[6] == -2

  var data = @[1, 2, 3, 4]
  block:
    var root = data.borrowMut()
    block:
      var pair = root.splitAtMut(2)
      block:
        var sub = pair.left.splitAtMut(1)
        sub.left[0] = 7
        pair.right[1] = 9
        sub.right[0] = 8
      pair.right[0] = 10
    root[2] = 11
  for x in data: echo x

main()
