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

type Batch = array[1, Windows]

proc arrayResult(): Batch =
  var a = @[1]
  result = [@[toOpenArray(a)]]

proc tupleCopy =
  var a = @[1]
  var x = (1, @[toOpenArray(a)])
  let y = x
  let empty: Windows = @[]
  x[1] = empty
  a.add 2
  discard y[1].len

func group(v: openArray[int]): Batch = [@[v]]

proc nestedArray =
  var a = @[1]
  let x = (1, group(a))
  a.add 2
  discard x[1][0].len

discard arrayResult()
tupleCopy()
nestedArray()

type Both = object
  source: openArray[int]
  saved: Windows

proc spread(x: var Both) = x.saved.add x.source

proc keepField =
  var a = @[1]
  var x = Both(source: toOpenArray(a), saved: @[])
  spread(x)
  x.source = []
  a.add 2
  discard x.saved.len

keepField()
