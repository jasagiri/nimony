import std/assertions

proc adjacent(last: int) =
  var data = @[1, 2, 3, 4, 5]
  block:
    let left = data.toMutOpenArray(0, 1)
    let right = data.toMutOpenArray(3, last)
    let middle = data.toMutOpenArray(2, 2)
    left[1] = 10
    middle[0] = 11
    right[0] = 12
    doAssert left[1] + middle[0] + right[0] == 33
  data.add 6
  doAssert data == @[1, 10, 11, 12, 5, 6]

proc reversed() =
  var a = [0, 1, 2, 3]
  let highPart = a.toMutOpenArray(2, 3)
  let lowPart = a.toMutOpenArray(0, 1)
  highPart[0] = 40
  lowPart[1] = 2
  doAssert highPart[0] + lowPart[1] == 42

adjacent(4)
reversed()
