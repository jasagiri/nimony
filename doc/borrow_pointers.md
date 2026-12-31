# Borrow checking through pointer aliases

The checker follows a stored address and its copies inside a routine.
Taking an address by itself leaves the owner writable. A view captures the
storage selected at the time the view is made.

```nim
proc example() =
  var a = @[1, 2]
  var b = @[3]
  var p = addr a
  let q = p
  q[].add 4
  block:
    let view = q[].toOpenArray()
    p = addr b
    p[].add 5            # b is independent
    # a.add 6            # rejected while view borrows a
    # q[].add 7          # the same conflict through a different name
    discard view[0]
  q[].add 8              # the view is gone
```

The reverse direction also matters. If the view was made from `a`, a
write through `p` or `q` conflicts whenever that pointer may still designate
`a`. Distinct object fields, tuple positions and constant array indices
are separated by the ordinary location checks.

## Copies, joins and stores

- Pointer assignments, tuple unpacking, swaps and pointer-to-pointer casts
  carry the possible targets. Storing an address in an object, tuple or
  fixed array also remembers the slot containing the pointer.
- A definite replacement changes the target of future accesses. A choice
  between two addresses keeps both candidates after a join. A loop includes
  targets from previous iterations.
- When a pointer selects a field holding a view, reading that field copies
  its existing loan. A definite store replaces the corresponding loan.
  A store through an uncertain pointer preserves the previous loans and
  adds the new ones to the possible destinations.
- An address of a field on a local `ref` follows the allocation site.
  Assigning a fresh object to the original variable leaves aliases of the
  old object associated with the old address.
- The checker handles direct forwarding, simple field accessors and direct
  pointer stores in visible procedure bodies. An opaque callee receiving
  an address can write through it. A copy of a pointer parameter can alias
  its original even when the allocation itself is unknown.

## Scope of the check

The analysis affects diagnostics only. There is no change to the pointer
representation or calling convention. It neither keeps a pointee alive
nor validates its alignment, bounds, allocation, deallocation or thread
safety. A pointer into a local buffer still cannot make a view of that
buffer safe to return.

The analysis does not discover that two unrelated incoming pointer values
coincide at runtime. It also cannot recover provenance after an integer
round trip or an arbitrary foreign operation. For an address into an
unchecked array, offsets can refer to the same backing storage. Unknown
indices, repeated allocation sites and deep recursive data structures may
therefore keep a loan alive conservatively. Call analysis is bounded and
does not summarize arbitrary chains of indirect calls or heap updates.

The immediate `addr(x)[]` expression used by `uncheckedBorrow(x)` keeps
its explicit unchecked semantics. A stored pointer followed by a later
dereference participates in alias tracking.

See `tests/nimony/borrows/tpointer_aliases.nim` for runnable examples and
`tpointer_aliases_errors.nim` for the rejected cases.
