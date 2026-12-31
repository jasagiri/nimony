# Borrows across suspension

These tests use the existing Nimony coroutine APIs. No scheduler, I/O,
thread pool or compiler extension is required. The code drives the
continuation on one thread. The scope that owns the buffer determines
where it is safe to make the view.

## A delayed call owns its data

In [tborrow_suspend](../tests/nimony/borrows/tborrow_suspend.nim), the
driver schedules `read(job, @[10, 20])`. The `sink seq[int]` parameter
puts the data under the frame's control. Only the frame creates an
`openArray` over it. A handle to the next step lives in the job. The
driver calls `advance` until reaching a stop, then distinguishes a park
from completion. Calling `complete` on the driver thread would wait for
the very wake that this thread needs to perform.

```text
delay read(job, input)
  -> runnable
  -> read 10, save delay(), suspend()
  -> parked  [total 10, cleanups 0, view still live]
     + wake(false) -> resume, read 20, leave view scope, append/read 30
     |             -> return and run defer  [total 60, cleanups 1]
     + wake(true)  -> resume, see cancellation, return and run defer
                     [total 10, cleanups 1]
  -> finished  [either path, a second wake returns false]
```

Cancellation is cooperative. The caller clears the saved continuation
before dispatching it. Even the cancel path must resume the parked
coroutine to let it return and release its locals. Dropping a handle or
just setting a Boolean would not do that. The driver keeps the job alive
until the final return. The test checks the cleanup count before waking,
after return, and after a redundant wake.

The compiler rejects two different operations in separate tests:

- [tborrow_suspend_delay_errors](../tests/nimony/borrows/tborrow_suspend_delay_errors.nim)
  tries to pass a caller-owned view to a delayed call. The scheduler
  may keep it past the caller's lifetime.
- [tborrow_suspend_errors](../tests/nimony/borrows/tborrow_suspend_errors.nim)
  resizes the frame's own sequence after a suspension while the view is
  needed by the next read. A park does not end the borrow.

## A direct iterator borrows until its loop exits

[tborrow_suspend_iterator](../tests/nimony/borrows/tborrow_suspend_iterator.nim)
calls a closure iterator by name in a `for` loop. The caller lends a view
while the frame yields. Normal exhaustion and an early `break` each run
the iterator's deferred action once, before the caller resizes the
sequence. The early exit exercises the runtime's iterator cancellation
path. This is a separate lifetime contract from a detached continuation.

## Verification and limits

From a built workspace run
`bin/hastur --no-build test tests/nimony/borrows`. The four tests use
`.output` and `.msgs` golden files. The examples demonstrate current
behavior. They do not add a blanket permission to pass views to
`delay`.

A multi-threaded implementation needs a single winner between wake and
cancel, a synchronized transfer of the continuation, and a join before
releasing the owner. It must also handle a second park during cleanup and
a failed submission. The local flag and continuation slot here implement
none of those cross-thread guarantees. Borrowing a caller buffer directly
would require a scoped API that proves every exit, including cancellation
and failure, joins the work before the buffer can go away.

## A scoped read on an OS thread

`std/borrowtasks.runBorrowed(source, read, cancel)` holds the caller in
scope while one OS thread reads a view of integer elements. Both callbacks
use the noncapturing Nim calling convention and are side-effect free.
Only the caller's cancellation check can raise. The read returns an integer.

The private job contains the descriptor and is kept in the caller's frame.
An atomic compare-and-exchange changes pending to reading on the worker
or to cancelled on the caller. Only the first transition succeeds. If
reading has started, cancellation no longer interrupts it. Failed thread
creation propagates the error before a join is owed. Once created, the
worker joins on every path, including when the cancellation check raises.
The parent reads the result after joining. The raw pointer passed to
`RawThread.create` stays internal to this scope.

This is a fork/join API. It does not permit a detached task to keep a
caller-owned view. The separate single-thread `delay` example above still
uses cooperative cancellation. See `tborrow_threads` for a read, a race
with cancellation and an exceptional return, and
`tborrow_threads_errors` for a rejected capturing callback.
