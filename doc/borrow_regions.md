# Reborrowing and splitting a mutable region

Import `std/borrowregions` to work with a sequence or array through a
short-lived, non-copyable `MutRegion[T]`. Indices are zero-based positions.
A region holds one private `MutOpenArray[T]` and carries its first argument's
borrow. Extracting a region does not allocate or copy the elements.

```nim
import std/[assertions, borrowregions]

proc update =
  var data = @[1, 2, 3, 4]
  block:
    var root = data.borrowMut()
    block:
      var child = root.reborrow(1, 3)
      child[0] = 7
    root[0] = 5
    block:
      var pair = root.splitAtMut(2)
      var part = pair.left.reborrow(0, 1)
      pair.right[0] = 8
      part[0] = 6
  data.add 9
  doAssert data == @[6, 7, 8, 4, 9]

update()
```

## B6 — scoped reborrows

`reborrow(first, past)` produces a child covering [first, past). Its parent
is passed by `var` and the result explicitly establishes a borrow of that
location. Reads return `lent T`. Writes require `var MutRegion[T]`. This
lets the existing checker reject overlapping writes to the parent,
including an attempted second reborrow, while a child is active.
A nested block gives the child a short lifetime and permits the next
reborrow as soon as the block ends. Even an empty child keeps the borrow.
Copy and duplication hooks are disabled. The parent may still be read.

## B4 — two independent regions

`splitAtMut(k)` accepts a mutable sequence, array or region. For length n,
the result has two fields, `left` covering [0, k) and `right` covering
[k, n). Thus each valid position belongs to exactly one field. The public
constructor checks 0 <= k <= n before conversion to inclusive bounds.
Empty regions use the canonical empty view 0 .. -1. All bounds checks use
`doAssert` so invalid inputs terminate even with assertions disabled.
For an array with a nonzero lower bound, k counts elements from that bound.

A function can accept both fields as distinct `var` arguments. It cannot
take the same field twice. Reborrowing the left field permits writes through
the right field. The underlying sequence cannot grow while borrowed.

These rules apply to handles created through this module. Existing raw
views keep their normal semantics. There is no general range inference for
independent slice calls, no claim about aliases reachable inside T, and no
change to compiler acceptance rules for existing code.

Run the cases with `bin/hastur --no-build test tests/nimony/borrows`.
The `tregion_*` examples cover child scope, sibling independence, nonzero
array bounds, all 45 split positions for lengths 0 through 8, invalid
intervals and split positions, illegal copying and overlapping writes.

## Direct slices on one named sequence or array

The compiler also compares the inclusive bounds of two direct system
slice calls. When the upper bound of one is a literal below the literal
lower bound of the other, the second mutable slice does not conflict with
the first one. The other two endpoints can be dynamic. A shared endpoint
overlaps. Calls that do not establish this ordering retain the whole
storage borrow, as do operations that can resize the owner. This rule
does not interpret indices relative to different descriptors as absolute
positions and does not use the names of user-defined constructors.
See `tdisjoint_views` and `tdisjoint_views_errors`.
