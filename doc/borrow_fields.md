# Borrowed object fields

Enable `{.feature: "borrowedFields".}` in the module declaring the type.
Existing programs without this opt-in retain the ordinary type-position
rules. An object with a borrowed field holds a reference to its source.
The checker treats it as a holder of a view. It remains possible to modify
a separate ordinary field of the holder.

```nim
{.feature: "borrowedFields".}
import std/syncio

type Reader[T] = object
  value: lent T

proc watch[T](x: var T): Reader[T] = Reader[T](value: x)

proc example() =
  var a = 10
  var b = 20
  block:
    var reader = watch(a)
    echo reader.value
    reader = Reader[int](value: b)
    a = 11
    echo reader.value
  b = 21

example()
```

## Read-only fields

A constructor must give an explicit location for every `lent` field.
A local `let` or `var`, a `var` or `out` parameter, an inline field, an
array element, or a sequence element selected by the system subscript
can supply the location. An immutable chain of local `let` pointers may
also refer to such a location. The chain must end in a known `addr`.
A temporary, constant, captured owner, by-value parameter, unknown
pointer or `ref` cannot establish a stable location.
To store an existing `openArray`, declare the field as that view directly.

The compiler inserts the address when constructing the holder and a
read-only dereference at a value use. The representation is the same
as a `lent` result in a tuple. Assigning to the field or passing it to
a writable parameter is an error. Copying the holder keeps the original
location borrowed. Reassign the whole holder to select new storage.
Scope and result checks also apply to local holders allocated as refs.
The reference count protects the heap object, while the borrow protects
the original storage. The restriction is shallow, as for a `lent` return.
A write through a tracked [pointer alias](borrow_pointers.md) conflicts
with the same loan. The immediate `uncheckedBorrow` escape is unchanged.

The tests in `tests/nimony/borrows/tborrow_fields*` exercise a generic
holder over a non-copyable element, rebinding, arrays, sequences,
read-only access, lifetime checks and invalidation during argument
evaluation. `tborrow_scalar_owned*` covers stable and conditional aliases.

## Exclusive scalar fields

A local `let` can hold one writable field. The use of `let` fixes which
location the field refers to. Assignment to the field writes that location.

```nim
{.feature: "borrowedFields".}
import std/syncio

type Writer[T] = object
  item: var T

proc update() =
  var x = 2
  block:
    let writer = Writer[int](item: x)
    writer.item = 4
    inc writer.item
  echo x # 5

update()
```

Construct a plain object with exactly one field, no base object and no
attached hooks. The field must borrow an initialized local `var` of the
same built-in integer, floating-point, character or Boolean type. A
captured variable cannot supply the storage. Direct access to that local
is suspended for the enclosing lexical scope, even after the writer's
last use. An existing shared loan of the local prevents construction.

Only the field can be used. Copying, passing, returning or capturing the
holder is an error. A shorter-lived reader can borrow the field, which
prevents writes through the writer until the reader is released. The
`tborrow_fields_mut*` and `tborrow_fields_reborrow_errors` tests cover
scope exit, exclusivity, reborrowing and the restrictions above.
