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
can supply the location. A temporary, a constant, a captured owner, a
value parameter or a location reached through a pointer or `ref` cannot.
To store an existing `openArray`, declare the field as that view directly.

The compiler inserts the address when constructing the holder and a
read-only dereference at a value use. The representation is the same
as a `lent` result in a tuple. Assigning to the field or passing it to
a writable parameter is an error. Copying the holder keeps the original
location borrowed. Reassign the whole holder to select new storage.
Scope and result checks also apply to local holders allocated as refs.
The reference count protects the heap object, while the borrow protects
the original storage. The restriction is shallow, as for a `lent` return.
Explicit raw pointer operations retain their normal unchecked semantics.

The tests in `tests/nimony/borrows/tborrow_fields*` exercise a generic
holder over a non-copyable element, rebinding, arrays, sequences,
read-only access, lifetime checks and invalidation during argument
evaluation. `tborrow_scalar_owned*` covers stable and conditional aliases.
