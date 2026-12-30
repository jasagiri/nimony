type
  Windows = seq[openArray[int]]
  Bag = object
    views: Windows
  Pack[T] = object
    item: T

proc copyBag =
  var a = @[1]
  var x = Bag(views: @[toOpenArray(a)])
  let y = x
  x.views = @[]
  a.add 2
  discard y.views.len

proc nested =
  var a = @[1]
  let x = Pack[Bag](item: Bag(views: @[toOpenArray(a)]))
  a.add 2
  discard x.item.views.len

proc escape(): Bag =
  var a = @[1]
  result = Bag(views: @[toOpenArray(a)])

func wrap(a: openArray[int]): Bag = Bag(views: @[a])

proc throughCall =
  var a = @[1]
  let x = wrap(a)
  a.add 2
  discard x.views.len

copyBag()
nested()
discard escape()
throughCall()
