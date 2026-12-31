# Last scalar read of a local view

Enable the experimental rule in one module with `{.feature: "lastViewRead".}`.
It is off by default, including in the v2 preset. No runtime code is inserted.

```nim
{.feature: "lastViewRead".}
import std/syncio
proc demo() =
  var s = @[10, 20]
  let v = s.toOpenArray()
  echo v[0]
  s.add 30
  echo s.len
demo()
```

An immutable, read-only openArray built by system.toOpenArray from a local
sequence in the procedure body may release its storage borrow after the last
statement that consumes it. Recognized uses are system.len and integer reads
through system.[] lowered to inline lent temporaries. The analysis follows those
temporaries through a scalar load into an integer local or a value argument.
It does not release a borrow while another argument is still being evaluated.

The analysis plans releases before the ordinary forward contract pass. It keys
uses by symbol and statements by IR cursor identity. A read anywhere in a loop
keeps the borrow through the entire loop. Captures, view copies, uses inside a
try, mutable views and unrecognized forms retain the usual lifetime. Other
holders, loop guards, allocation identities and callback effects keep their
own lifetimes. Use a lexical block where the experiment cannot prove the
last read. See tests/nimony/borrows/tlast_view* for the boundary.

If the last enclosing statement is an if, each arm is checked against its
own last use. A branch without reads can update the owner immediately. The
existing flow journal rolls back that release before scanning the sibling.
A use after the join disables this refinement. Loops remain atomic and
the pass does not attempt a general control-flow fixed point.

## Pointer receivers

A local descriptor constructed from a named pointer dereference is
eligible for the same final-read check. It keeps the storage captured
when the view was created. Reading the descriptor for the last time
ends its loan and leaves [pointer aliases](borrow_pointers.md) available
for later accesses.
