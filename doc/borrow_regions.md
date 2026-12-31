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
lets the checker reject overlapping writes to the parent and overlapping
siblings while a child is active. Direct children of a named parent may
coexist if the compiler can prove their intervals do not overlap.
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

The split guarantees separation by position. It makes no claim about
aliases reachable inside T.

Run the cases with `bin/hastur --no-build test tests/nimony/borrows`.
The `tregion_*` examples cover child scope, sibling independence, nonzero
array bounds, all 45 split positions for lengths 0 through 8, invalid
intervals and split positions, illegal copying and overlapping writes.

## Proving that two intervals are disjoint

For two direct system slices of a named sequence or array the bounds are
inclusive. A slice ending at `last` lies before one starting at `first`
when `last < first`. A shared endpoint overlaps. For two calls to
`reborrow` on a named region, the upper endpoint is exclusive, so
`past <= first` suffices. A write through a region is a one-element access.
An empty interval does not overlap another access. The storage loan still
prevents growing the sequence while any view is live.

```nim
proc update(data: var seq[int]; k: int) =
  if k > 0 and k < data.len:
    let left = data.toMutOpenArray(0, k - 1)
    let right = data.toMutOpenArray(k, data.len - 1)
    left[k - 1] = 7
    right[0] = 8
```

The checker uses the integer facts already proved at the access in Final IR.
These include branch guards and procedure preconditions. At a join only
facts valid on every incoming path can establish separation. A literal
offset such as `k - 1` also needs proof that the arithmetic stays in range.
One pair of ordered endpoints suffices, even when the other endpoints are
unknown. No runtime comparison is inserted.

The compiler can read a saved bound again when it is a signed integer
literal, an unaliased by-value integer parameter, or an unaliased plain
integer `let` initialized outside loops. It cannot use the present value
of a mutable variable as evidence of what a descriptor captured earlier.
Use an explicit `let` to keep a stable copy. An unknown ordering keeps
the ordinary conflict. Indices on different descriptors are never
compared as if they were absolute. User-defined constructors with the same
names are outside this rule.

The system's read-only sequence slice uses an implicit conversion to a
whole-sequence view. For a direct `let part = s.toOpenArray(lo, hi)`
the compiler can recover the outer bounds by identifying that exact
conversion in the initializer. A re-slice of a named intermediate does
not inherit this shortcut.

The same comparison applies to child slices and element writes on a named
`MutOpenArray` with [lastViewRead](borrow_last_read.md) enabled.
See `tdisjoint_views`, `tproven_slices` and their error cases.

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
