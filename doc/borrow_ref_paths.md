# Tracking views in local reference graphs

Two local names can keep the same heap cell alive. They can also lead
to it through fields, tuples, or fixed arrays. If a field in the cell
holds a view, the source must stay valid for all of those paths.

```nim
type
  Reader = ref object
    data: openArray[int]
  Pair = object
    left, right: Reader

proc update(flag: bool) =
  var a = @[1]
  var b = @[2]
  var c = @[3]
  let x = Reader(data: toOpenArray(a))
  let y = Reader(data: toOpenArray(b))
  let pair = Pair(left: x, right: y)
  block:
    let selected = if flag: pair.left else: pair.right
    selected.data = toOpenArray(c)
  # Either x or y can still hold its old descriptor. One holds c.
  x.data = []
  y.data = []
  a.add 4
  b.add 5
  c.add 6
```

The checker records the allocation site together with each local
field path in the Final IR borrow journal. Joining branches keeps the
union of the possible sites. A store updates the selected field and
adds the new borrow to every reachable alias. It retires a previous
borrow through a second path only when both paths denote the same
cell. If both arms above instead select `x`, the store immediately
releases the old borrow of `a`.

Replacing a reference field changes which cell the containing object
leads to. Copies of the old reference keep their own targets. Assigning
to a field of the referenced object changes the contents of that cell
for every alias. Tuple assignment and swap capture both right-hand
sides before updating either destination. A field leading back to a
caller-owned cell cannot receive a view of shorter-lived local storage,
even inside a locally constructed wrapper.

## Conservative cases

A dynamic index can select multiple elements. An allocation inside a
loop can describe several live cells. A call can return or rearrange
references without exposing the selected field. In these cases the
checker keeps possible borrows when identity or the field path is
uncertain. Unknown layouts and very deep paths can therefore require
ending a holder's scope before resizing the source. Ordinary reference
counting and the explicit unchecked raw-pointer rules are unchanged.

See `tests/nimony/borrows/tview_ref_paths.nim` and
`tests/nimony/borrows/tview_ref_paths_errors.nim` for executable cases.
