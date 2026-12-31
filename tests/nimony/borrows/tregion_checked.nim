import std/[assertions, borrowregions]

proc update(a, b: var MutRegion[int]) =
  a[0] = 9
  b[0] = 7

proc check(k: int) =
  var s = @[1, 2, 3, 4, 5]
  block:
    var ranges = [(k, 4), (0, k), (4, 5)]
    var pieces = s.tryBorrowDisjoint(ranges)
    doAssert pieces.status == regionsReady
    ranges[0] = (0, k)
    update(pieces.parts[0], pieces.parts[1])
    pieces.parts[2][0] = 10
  s.add 6
  doAssert s == @[7, 2, 9, 4, 10, 6]
  block:
    let failed = s.tryBorrowDisjoint([(0, k), (k, 4), (0, 1)])
    doAssert failed.status == overlappingRegions
    for i in 0 ..< 3: doAssert failed.parts[i].len == 0
  block:
    let invalid = s.tryBorrowDisjoint([(0, 1), (0, 1), (k, high(int))])
    doAssert invalid.status == invalidBounds
    for i in 0 ..< 3: doAssert invalid.parts[i].len == 0
  block:
    var parent = s.borrowMut()
    block:
      var pair = parent.tryBorrowDisjoint([(k, 4), (0, k)])
      doAssert pair.status == regionsReady
      var child = pair.parts[0].reborrow(1, 2)
      pair.parts[1][0] = 8
      child[0] = 3
    parent[4] = 99
  doAssert s == @[8, 2, 9, 3, 99, 6]
  block:
    var parent = s.borrowMut()
    var view = parent.reborrow(1, 5)
    var pieces = view.tryBorrowDisjoint([(0, 1), (3, 4)])
    doAssert pieces.status == regionsReady
    update(pieces.parts[0], pieces.parts[1])
  doAssert s == @[8, 9, 9, 3, 7, 6]
  var a: array[4..6, int] = [1, 2, 3]
  block:
    var group = a.tryBorrowDisjoint([(k, 3), (1, 1), (0, 1)])
    doAssert group.status == regionsReady and group.parts[1].len == 0
    update(group.parts[0], group.parts[2])
  doAssert a[4] == 7 and a[5] == 2 and a[6] == 9

proc exhaustive(n: int) =
  # The oracle checks membership at every position independently.
  var data = newSeq[int](n)
  for i in -1 .. n + 1:
    for j in -1 .. n + 1:
      for k in -1 .. n + 1:
        for l in -1 .. n + 1:
          var expected = regionsReady
          for p in 0 ..< n:
            if i <= p and p < j and k <= p and p < l:
              expected = overlappingRegions
          if i < 0 or i > j or j > n or k < 0 or k > l or l > n:
            expected = invalidBounds
          var pair = data.tryBorrowDisjoint([(i, j), (k, l)])
          doAssert pair.status == expected
          if pair.status == regionsReady:
            doAssert pair.parts[0].len == j - i
            doAssert pair.parts[1].len == l - k
            for p in 0 ..< pair.parts[0].len: pair.parts[0][p] = 1
            for p in 0 ..< pair.parts[1].len: pair.parts[1][p] = 2
            for p in 0 ..< pair.parts[0].len: doAssert pair.parts[0][p] == 1
          else:
            doAssert pair.parts[0].len == 0 and pair.parts[1].len == 0
  data.add 7

check(2)
for n in 0 .. 5: exhaustive(n)
doAssert regionStatus(0, [(0, 0), (0, 0)]) == regionsReady
doAssert regionStatus(5, [(0, 5), (3, 3)]) == regionsReady
doAssert regionStatus(high(int), [(low(int), high(int))]) == invalidBounds
doAssert regionStatus(high(int), [(0, high(int)), (high(int), high(int))]) == regionsReady

proc descriptors() =
  var s = @["first", "second", "third"]
  block:
    let empty: array[0, RegionBounds] = []
    let none = s.tryBorrowDisjoint(empty)
    doAssert none.status == regionsReady
  block:
    let ranges: array[4..5, RegionBounds] = [(0, 1), (2, 3)]
    var p = s.tryBorrowDisjoint(ranges)
    doAssert p.status == regionsReady
    p.parts[0][0] = "new"
    p.parts[1][0] = "end"
  doAssert s[0] == "new" and s[1] == "second" and s[2] == "end"

descriptors()
