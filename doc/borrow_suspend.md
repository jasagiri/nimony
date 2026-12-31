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

## Asynchronous reads with checkpoints

`startBorrowed` starts a worker and returns a move-only `BorrowTask[T,R]`.
The handle retains a read-only loan, including when it is paused or has
already been joined. Keep it in a block to make the storage reusable at
the end of that block. A task that must outlive a local sequence can
instead take the sequence by `sink` via `startOwned`. Its `OwnedTask[T,R]`
has no dependency on the caller's storage. Both use the same operations.

```nim
import std/[borrowtasks, assertions]

func sum(s: openArray[int]; acc: int): int {.nimcall.} =
  result = acc
  for x in s: result += x

proc example() {.raises.} =
  var a = @[1, 2, 3]
  block:
    var task = startBorrowed(a.toOpenArray(), 0, sum, 2)
    let checkpoint = task.waitBorrowed()
    doAssert checkpoint.phase == taskPaused and checkpoint.value == 3
    let final = task.finishBorrowed()
    doAssert final.phase == taskCompleted and final.value == 6
  a.add 4
```

The chunk size must be positive. Input elements and accumulators are
numbers, characters or Booleans. The reducer is a noncapturing, pure,
nonraising procedure. It receives a read-only chunk and an accumulator.
Empty inputs return the initial value without invoking the reducer.

With `startBorrowed` or `startOwned`, the worker owns one passive frame. It advances its continuation to the
next suspension or return and publishes the accumulator, processed count
and phase under a lock. Only that worker touches the saved continuation.
The owner can run unrelated code or start other jobs. There is one OS
thread per handle, including while parked. This API does not submit work
to the global thread pool.

* `pollBorrowed` returns the latest published snapshot. `waitBorrowed`
  waits on a condition variable until a checkpoint or a terminal state.
* Set `paused = true` to hold the task at the initial checkpoint.
  `resumeBorrowed` claims a paused chunk once. A second call only succeeds
  if the next checkpoint has already been reached.
* `cancelBorrowed` requests cancellation once. A chunk in progress can
  still contribute its result. A suspended frame is resumed to let it
  return. It does not call the reducer after observing cancellation.
* `finishBorrowed` drains any remaining work unless cancelled, then joins.
  Repeating it returns the same result. Destruction requests cancellation
  and joins if needed, including when unwinding an exception. A failed
  thread creation releases the synchronization objects without joining.

The handle has one controlling thread. A reducer that never returns can
hold up cancellation and scope exit. Detached loans and callbacks that
capture a local environment remain unsupported. See `tborrow_async`
and its three companion rejection tests in `tests/nimony/borrows`.

## Reusing a bounded set of workers

`newBorrowPool(n)` starts exactly `n` worker threads for one controlling
thread. `submitBorrowed` and `submitOwned` share the pool across element
and result types. The source stays first so the borrowed handle carries the
same loan as `startBorrowed`. The pool is the second argument. Both calls
return the existing move-only handles with the same progress operations.

```nim
import std/[assertions, borrowtasks]

func total(s: openArray[int]; acc: int): int {.nimcall.} =
  result = acc
  for item in s: result += item

proc example() {.raises.} =
  let pool = newBorrowPool(1)
  var data = @[1, 2, 3]
  block:
    var first = submitBorrowed(data.toOpenArray(), pool, 0, total, 1)
    doAssert first.waitBorrowed().value == 1
    # Even one worker can service a second job while the first is paused.
    var second = submitOwned(@[4, 5], pool, 0, total, 1)
    doAssert second.finishBorrowed().value == 9
    doAssert first.finishBorrowed().value == 6
  data.add 4
  pool.shutdown()
```

* `workerCount(pool)` is the number of live workers. The pool has one
  FIFO of runnable chunks and no fixed limit on the number of handles.
  A worker executes at most one chunk per turn. The task stores the
  accumulator and processed count at a checkpoint. A paused task occupies
  no worker and can resume on any of them. Draining a task puts its next
  chunk at the back of the queue.
* The pool and all of its handles have one controlling thread. Control
  operations are for that thread only. Workers run pure, noncapturing,
  nonraising scalar reducers outside the queue lock. The lock protects
  the queue, each checkpoint and cancellation. Worker pointers refer to
  stable task storage, even when a handle moves.
* Cancellation removes a queued job or stops a paused job immediately.
  A running chunk may publish one more result. The destructor waits until
  no worker can touch the task, including during exception unwinding.
  Joining, cancelling or shutting down does not shorten the handle's loan.
* `shutdown(pool)` and pool destruction cancel unfinished jobs and join
  every worker. Repeated shutdown is safe. Handles may outlive the pool.
  Completed results remain available and paused jobs report
  `taskCancelled` with their last checkpoint. To complete all jobs,
  call `finishBorrowed` on each before shutdown.
* A nonpositive worker count, a nonpositive chunk size or a submission
  after shutdown raises `ValueError`. If thread creation fails, the
  constructor joins the workers already started and propagates the error.
  A reducer that does not return can still delay cancellation and joining.

`tborrow_pool` covers mixed types, more jobs than workers, races,
exception unwinding and shutdown. Its companion rejection tests cover
escaping storage, mutation, copying and invalid callbacks.
