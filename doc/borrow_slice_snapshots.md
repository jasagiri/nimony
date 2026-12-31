# Proving slice bounds that can change

The compiler compares the intervals of [direct slices and mutable
regions](borrow_regions.md) using facts known at the point of access.
A bound can come from a changing local integer. Each eligible slice
remembers the endpoint at creation. Later assignments to the integer
do not change that endpoint.

```nim
proc nextIndex(k: int) =
  if k >= 0 and k < 3:
    var data = [1, 2, 3, 4]
    var edge = k
    let left = data.toMutOpenArray(0, edge)
    inc edge
    let right = data.toMutOpenArray(edge, 3)
    right[0] = left[k] + 20

nextIndex(1)
```

Here the guard proves that the increment is in range. The upper bound
of `left` is one less than the new `edge`, so the two inclusive
intervals are disjoint. If the increment ran on only one branch, a
later join could also represent an execution where the endpoints were
equal. The second slice would then conflict with the first.

## What is tracked

For an eligible mutable endpoint the checker creates a fresh integer
variable in the compiler's fact database. It records both inequalities
of the equality between that variable and the expression that computed
the endpoint. Assignment and branch analysis preserve the relationships
that still follow. A fact lost on one incoming path cannot justify a
write after the join. The variable has no runtime storage.

* Signed integer literals, unaliased by-value integer parameters and
  ordinary integer locals participate. The checker accepts a chain of
  additions and subtractions of literals if **every** intermediate result
  fits its type. A literal can be on either side of addition.
* For a direct local initialized outside a loop, the stored endpoint
  follows the loan through descriptor copies. A direct assignment of
  another slice to a local variable creates new bounds for that loan.
* Inside a loop a direct `let` slice can use a changing index, an integer
  loop variable or another local declared in that iteration. The proof
  applies only to that holder. A copy carried on a back edge may refer
  to an earlier iteration. A rebindable holder in a loop may also receive
  an old copy. Neither can use the new iteration's snapshot as evidence.
* The rule covers system slices, half-open `MutRegion.reborrow` calls
  and parent accesses. Raw `MutOpenArray` child checks still require
  [lastViewRead](borrow_last_read.md). Passing a whole storage object
  to a resizing operation is still a conflict.

Unknown values, escaped addresses, captures and unsupported arithmetic
give no additional evidence. If one endpoint pair is enough to prove
separation, the other endpoints need no proof. The ordinary range and
lifetime checks continue to apply.

See `tests/nimony/borrows/tslice_snapshots.nim` and
`tslice_snapshots_errors.nim` for the executable examples and expected
diagnostics. Existing `tproven_slices` tests cover the immutable cases.

## Pointer receivers

A pointer to one known array or sequence uses the owner's coordinate
system. The compiler keeps the original bound expressions and the owner
selected at creation, even if the pointer is later redirected. Independent
or unknown offsets into raw memory do not establish disjointness.
