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

## Checking a group at run time

Use `tryBorrowDisjoint` when the ordering of the endpoints is unknown.
Pass a mutable sequence, fixed array, or `MutRegion` and an array of
`(first, past)` pairs. Each interval is half open. Positions start at
zero relative to the source, including a subregion or an array with a
different lower bound. The number of intervals is fixed at compilation.
Their endpoints may be calculated at run time.

```nim
import std/borrowregions

proc update(data: var seq[int]; a, b: int): RegionStatus =
  var group = data.tryBorrowDisjoint([(b, data.len), (0, a)])
  if group.status == regionsReady:
    for i in 0 ..< group.parts[0].len: group.parts[0][i] = 7
    for i in 0 ..< group.parts[1].len: group.parts[1][i] = 8
  result = group.status
```

The implementation first checks every endpoint against the length. An
invalid or reversed interval produces `invalidBounds`. Two nonempty
intervals sharing at least one element produce `overlappingRegions`.
Empty intervals anywhere within the source are valid, including at
the end. On either failure the entire group consists of empty regions.
No out-of-bounds endpoint is converted to an inclusive index. The checks
run in release and danger builds.

On success the parts appear in request order, indexed from zero. The
descriptors record the intervals at construction. Later changes to the
bounds array have no effect. The comparison takes quadratic time in the
number of intervals and uses no heap allocation. For a preliminary check
without taking a loan use `regionStatus(length, bounds)`. The borrowing
operation always checks again against the actual length.

Keep the group in a block. Even a failed attempt keeps the source loan
until the group goes out of scope. The compiler checks the group like
`splitAtMut`, so two different constant part indices can be passed to
separate mutable parameters. Use `borrowMut` and `reborrow` for nested
regions. A freely copied `MutOpenArray` descriptor cannot serve as the
exclusive parent of a group. The ordinary static rules still apply to
separately constructed slices.

See `tregion_checked` for the element-by-element oracle and
`tregion_checked_errors`, `tregion_checked_copy_errors` for diagnostics.

Use `group.parts[0].readView()` to lend the first part as an
`openArray` to a reader. The group protects that part until the reader
releases its loan. A different part, such as `group.parts[1]`, can still
be updated. See `tborrow_stage4` for a pooled read.
