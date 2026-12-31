# Storing a read-only element borrow

Import `std/borrowed` to opt in. This library experiment uses the existing
view checker and needs no new syntax. `Scalar[T]` owns one inline element,
backed by an array of length one. `Borrowed[T]` holds a private
`openArray[T]` of length zero or one. Ordinary object fields can store the
handle. No pointer conversion or lifetime override is exposed by this API.

```nim
import std/[borrowed, syncio]

type Reader = object
  item: Borrowed[int]

proc main =
  var cell = initScalar(42)
  block:
    let reader = Reader(item: cell.borrow)
    echo reader.item.get
  cell = initScalar(7)
  var data = @[10, 20]
  block:
    let last = data.borrowAt(1)
    if last.hasValue:
      echo last.get
  data.add 30

main()
```

## Storage and access (B3)

- `initScalar` consumes its input. To observe an existing array or sequence
  element directly, use `borrowAt` instead of moving it into a cell.
- Positions are zero-based relative to the passed view. Invalid positions
  return an empty handle, which still borrows the input conservatively.
  `get` checks for emptiness and panics before indexing. Use `hasValue`
  for an optional selection. Initialize handles through these constructors.
- Copying a handle copies the descriptor without copying the element.
  `get` returns `lent T`. Reading a field directly avoids a value copy.
  Binding the returned element to a new value can still require a copy.
- The checker tracks the container, even if the selected element is known.
  Finish the block before replacing the owner or resizing its sequence.
  Read-only access to an element does not imply deep immutability through
  references it contains. Mutable handles and arbitrary `lent` fields are
  outside this API. See [borrowed object fields](borrow_fields.md) for
  the opt-in language feature.

## A handle stored behind a reference (B8)

For the tested construction, the caller owns a local sequence. A freshly
allocated reader contains a handle to its first element. Returning the
reader from a procedure carries a borrow of the first argument. The
reader's reference count governs the heap cell. It cannot keep the
sequence's buffer valid across a resize.

| Operation | Ordinary ref | owned ref with counted alias |
|---|---|---|
| Read through an alias | Allowed | Allowed |
| Resize the observed source | Rejected | Rejected |
| Rebind the field through the alias and read through the original | Reads the new selection | Reads the new selection |
| Resize the old source immediately after rebinding | Allowed for a stable direct alias | Allowed through an unmodified direct counted alias |
| Resize both sources after leaving the block | Allowed | Allowed |

For the owned case, enable `{.feature: "ownedRefs".}`. Borrow tracking must
distinguish the owning edge from the shared descriptor. The alias is an
ordinary counted reference. An implicit conversion from owner to a counted
reference to the same type preserves the identity of the heap cell. A
conditional alias may reach several cells, so the checker keeps all the
old sources in that case. No change to reference counting is required.
The result covers direct, local holders. Dynamic graphs, arbitrary aliases,
and references used as the **source** of the underlying storage need a
separate ownership contract.

## Reproduce

Build the tools and run `bin/hastur --no-build test tests/nimony/borrows`.
The `tborrow_scalar*` tests use an element type with copying disabled,
exercise invalid indices, and check diagnostics for source mutation,
writing through the handle, and returning a local borrow. The `_ref` and
`_owned` pairs check the two heap cases. The owned test reuses the old source after the
field is replaced, while both references still live. A conditional
alias must retain all sources.
