# Both assignments replace storage borrowed by another part of their RHS.
proc overwriteField =
  type Buffer = object
    data: seq[int]
    view: openArray[int]
  var b = Buffer(data: @[1], view: [])
  b = Buffer(data: @[2], view: toOpenArray(b.data))
  discard b.view.len

proc overwriteSource =
  var a = @[1]
  var view: openArray[int] = []
  (a, view) = (@[2], toOpenArray(a))
  discard view.len

overwriteField()
overwriteSource()
