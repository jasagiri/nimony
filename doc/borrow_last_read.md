# Last use of a local view

Enable the experimental rule in one module with `{.feature: "lastViewRead".}`.
It is off by default, including in the v2 preset. The compiler changes when it
checks for conflicts. It inserts no runtime code and leaves destruction at
the ordinary scope exit.

```nim
{.feature: "lastViewRead".}
import std/[borrowregions, syncio]

proc demo() =
  var s = @[10, 20]
  let v = s.toOpenArray()
  let copy = v
  let n = copy[0]
  s.add n
  var parent = s.borrowMut()
  var child = parent.reborrow(1, 2)
  child[0] = 30
  parent[0] = 40
  s.add 50
  echo s[0], " ", s[1], " ", s.len

demo() # 40 30 4
```

## Recognized lifetimes

The checker tracks locals initialized by the system's `toOpenArray` and
`toMutOpenArray`, direct descriptor copies, and the `borrowMut`, `reborrow`
and `splitAtMut` constructors from `std/borrowregions`. It follows a direct
source or a field path. A read of a copy keeps the original live too.
Each descendant keeps its ancestors live, so a write through a child cannot
end the loan that prevents the grandparent from being resized. Each side
of a split keeps the split alive. The ordinary conflict checks still
distinguish the two fields.

Uses the checker understands include length, indexed writes, and indexed
reads of built-in integer, floating-point, Boolean or character elements.
It follows the compiler's inline `lent` and `var` temporaries through the
load, including a load into a scalar local, a primitive binary expression
or a by-value argument. This keeps a loan active during the evaluation of
later arguments of the same call.

A capture, reassignment, address escape or unrecognized use preserves the
usual lifetime of that holder and its ancestors. General `var` references,
arbitrary user-declared containers and user-defined operations with the
same names as the library routines do not get this rule. Iterator bodies
are excluded. Where the proof is insufficient an explicit block still
provides a lifetime boundary.

## Mutable parent and child views

With this feature enabled, a direct copy of a named `MutOpenArray` borrows
the entire parent. A system `toMutOpenArray(first, last)` re-slice borrows
the inclusive range in the parent's index space. The checker permits
simultaneous siblings when [their bounds](borrow_regions.md) prove
they are disjoint, including on a branch that establishes the ordering.
A write through the parent outside that range is allowed too. The check
uses each live loan's own range, including after a branch rebinds a child.

An overlapping mutable access, including passing the parent to a procedure
that accepts a mutable view, must wait until the child dies. Unknown indices
may overlap. The raw indexing operator can produce a `var` reference, so the
same check covers an indexed read through the mutable parent. Reading
`len` remains valid. The rule compares direct references to the same parent
symbol. It does not track arbitrary aliases through objects or user-defined
slice constructors. Use `std/borrowregions` for non-copyable region handles.

## Control flow

The pass builds predecessor edges over the procedure's Final IR, before
the forward contract pass. A worklist seeded with uses propagates each
live holder to its predecessors until reaching its definition. Each
(statement, holder) pair is inserted once, including on back edges.
Statement identity comes from the IR cursor and holder identity from the
symbol. The forward journal retires dead descriptors at statement entry
and rolls those retirements back when checking a sibling. It preserves
loop guards, captured-call effects, allocation identities and field loans.

* An `if` or `case` arm may mutate the owner if every continuation from
  the mutation has finished reading the view. A later join that still
  reads the view keeps it live on all incoming paths.
* A loop back edge keeps the next iteration's uses live. A path leaving by
  `break` or `return` can have a different last use. A fresh declaration
  inside a loop starts a new lifetime. A `for` also has an exit when its
  iterator is exhausted.
* Raising calls and explicit raises can reach exception handlers. Unknown
  targets and early exits are treated conservatively. A `finally` or a
  lowered `defer` has to be safe on all exits. Cleanup is treated as a
  single use, without attempting to shorten a loan inside the cleanup.
  Unmodeled transfers disable shortening for the procedure.

Run `bin/hastur --no-build test tests/nimony/borrows` after rebuilding.
See `tlast_view_flow.nim` and `tlast_view_flow_errors.nim` for branch, loop,
exception, descriptor-copy and reborrow cases, and `tlast_view_read_errors`
for captures, defer and argument evaluation.

See `tlast_view_children.nim` and `tlast_view_children_errors.nim` for
sequential reborrows, simultaneous siblings, parent writes and copies.

## Pointer receivers

A local descriptor constructed from a named pointer dereference is
eligible for the same final-read check. It keeps the storage captured
when the view was created. Reading the descriptor for the last time
ends its loan and leaves [pointer aliases](borrow_pointers.md) available
for later accesses.
