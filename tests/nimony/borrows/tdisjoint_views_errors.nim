proc overlap() =
  var data = @[1, 2, 3]
  let x = data.toMutOpenArray(0, 1)
  let y = data.toMutOpenArray(1, 2)
  x[0] = y[1]

proc unknown(k: int) =
  var data = @[1, 2, 3]
  let x = data.toMutOpenArray(0, 1)
  let y = data.toMutOpenArray(k, 2)
  x[0] = y[0]

proc resize() =
  var data = @[1, 2, 3]
  let x = data.toMutOpenArray(0, 0)
  let y = data.toMutOpenArray(1, 2)
  data.add 4
  x[0] = y[0]

proc toMutOpenArray(data: var seq[int]; a, b: int; dummy: bool): MutOpenArray[int] =
  data.toMutOpenArray()

proc userCode() =
  var data = @[1, 2, 3]
  let x = data.toMutOpenArray(0, 0)
  let y = data.toMutOpenArray(1, 2, true)
  x[0] = y[0]

overlap()
unknown(2)
resize()
userCode()
