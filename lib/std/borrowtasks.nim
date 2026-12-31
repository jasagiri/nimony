## Scoped, joined reads on a worker thread.
##
## The caller keeps ownership of the buffer until the worker has joined.
## The worker and the caller race to claim or cancel the read exactly once.
## The callbacks cannot capture a local environment. Only integer elements
## cross the thread boundary. A worker can only return an integer.

import std/[atomics, rawthreads]

type
  BorrowResult* = object
    cancelled*: bool
    value*: int
  ThreadReader*[T] = proc (input: openArray[T]): int {.nimcall, noSideEffect.}
  CancelCheck* = proc (): bool {.nimcall, noSideEffect, raises.}
  Job[T] = object
    source: openArray[T]
    read: ThreadReader[T]
    state: int32
    value: int

const
  pending = 0'i32
  reading = 1'i32
  cancelled = 2'i32

proc claim(state: var int32; choice: int32): bool =
  var expected = pending
  atomicCompareExchange(state, expected, choice)

proc worker[T: SomeInteger](p: pointer) {.nimcall.} =
  let job = cast[ptr Job[T]](p)
  if claim(job.state, reading):
    job.value = job.read(job.source)

proc runBorrowed*[T: SomeInteger](source: openArray[T]; read: ThreadReader[T];
                                  cancel: CancelCheck): BorrowResult {.raises.} =
  ## Evaluate cancel once on the caller while a worker can start reading.
  ## Cancellation can only win before the read starts. In every successful
  ## submission the worker joins, even when the caller's callback raises.
  var job = Job[T](source: source, read: read, state: pending, value: 0)
  var thread {.noinit.}: RawThread
  proc start(p: pointer) {.nimcall.} = worker[T](p)
  create(thread, start, addr job)
  block:
    defer: join(thread)
    if cancel():
      discard claim(job.state, cancelled)
  result = BorrowResult(cancelled: atomicLoad(job.state) == cancelled, value: job.value)
