## Joined reads on worker threads.
##
## runBorrowed performs one integer read. Checkpointed reductions use a
## dedicated thread (startBorrowed/startOwned) or a reusable BorrowPool
## (submitBorrowed/submitOwned). Handles are move-only. Destruction cancels
## unfinished work and waits for active readers.

import std/[atomics, rawthreads, locks, assertions]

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

type
  TaskScalar* = SomeNumber | bool | char
  BorrowPhase* = enum
    taskRunning, taskPaused, taskCompleted, taskCancelled
  BorrowProgress*[R] = object
    phase*: BorrowPhase
    processed*: int
    value*: R
  BorrowReducer*[T, R] = proc (part: openArray[T]; acc: R): R {.nimcall, noSideEffect.}

include private/borrowpool

type
  ReadCell[T, R, L] = object
    ticket: nil PoolTicket
    thread: RawThread
    lock: Lock
    changed: Cond
    loan: L
    reduce: BorrowReducer[T, R]
    size: int
    progress: BorrowProgress[R]
    drain, stop, joined: bool
  ReadOwner[T, R, L] = ref ReadCell[T, R, L]
  ReadTask[T, R, L] = object
    ## Keep a view here as well as on the stable heap cell, so moving this
    ## handle preserves its loan. Owned jobs use an empty seq as a marker.
    loan: L
    owner: nil ReadOwner[T, R, L]

  BorrowTask*[T, R] = ReadTask[T, R, openArray[T]]
  OwnedTask*[T, R] = ReadTask[T, R, seq[T]]

proc `=copy`[T, R, L](dest: var ReadTask[T, R, L]; src: ReadTask[T, R, L]) {.error.}
proc `=dup`[T, R, L](src: ReadTask[T, R, L]): ReadTask[T, R, L] {.error.}

func `=wasMoved`[T, R, L](task: var ReadTask[T, R, L]) {.nodestroy, inline.} =
  `=wasMoved`(task.owner)
  `=wasMoved`(task.loan)

proc settle[T, R, L](cell: ReadOwner[T, R, L]; cancel: bool) =
  let job = cell.ticket
  if job != nil:
    settleJob(job, cancel)
  elif not cell.joined:
    acquire(cell.lock)
    if cancel: cell.stop = true
    else: cell.drain = true
    signal(cell.changed)
    release(cell.lock)
    join(cell.thread)
    cell.joined = true

proc `=destroy`[T, R, L](task: ReadTask[T, R, L]) {.sideEffect.} =
  let cell = task.owner
  if cell != nil:
    settle(cell, true)
    if cell.ticket == nil:
      deinitCond(cell.changed)
      deinitLock(cell.lock)
  `=destroy`(task.owner)
  `=destroy`(task.loan)

type
  ReadFrame[T, R] = object
    # Only the worker can access this frame or its saved continuation.
    input: openArray[T]
    reduce: BorrowReducer[T, R]
    size, processed: int
    value: R
    stop: bool
    resume: Continuation

proc reduceChunks[T, R: TaskScalar](f: ptr ReadFrame[T, R]) {.passive.} =
  while not f.stop and f.processed < f.input.len:
    let first = f.processed
    let next = first + min(f.size, f.input.len - first)
    f.value = f.reduce(f.input.toOpenArray(first, next - 1), f.value)
    f.processed = next
    if next < f.input.len:
      f.resume = delay()
      suspend()

proc readChunks[T, R: TaskScalar; L](cell: ptr ReadCell[T, R, L]; data: openArray[T]) =
  var frame = ReadFrame[T, R](input: data, reduce: cell.reduce,
    size: cell.size, value: cell.progress.value)
  var next = delay reduceChunks(addr frame)
  acquire(cell.lock)
  while true:
    while cell.progress.phase == taskPaused and not cell.stop and not cell.drain:
      wait(cell.changed, cell.lock)
    frame.stop = cell.stop
    cell.progress.phase = taskRunning
    release(cell.lock)
    # Even a cancelled frame must return normally to release its locals.
    while not next.stopping: next = advance(next)
    acquire(cell.lock)
    cell.progress.value = frame.value
    cell.progress.processed = frame.processed
    if next.finished:
      cell.progress.phase = if cell.stop: taskCancelled else: taskCompleted
      break
    next = frame.resume
    frame.resume = Continuation(fn: nil, env: nil)
    if not cell.stop and not cell.drain:
      cell.progress.phase = taskPaused
      broadcast(cell.changed)
  broadcast(cell.changed)
  release(cell.lock)

proc launch[T, R: TaskScalar; L](cell: ReadOwner[T, R, L]; start: proc (p: pointer) {.nimcall.}) {.raises.} =
  doAssert cell.size > 0
  initLock(cell.lock)
  initCond(cell.changed)
  try:
    create(cell.thread, start, addr cell[])
  except:
    deinitCond(cell.changed)
    deinitLock(cell.lock)
    raise

proc startBorrowed*[T, R: TaskScalar](source: openArray[T]; initial: R;
    reduce: BorrowReducer[T, R]; chunkSize: int; paused = false): BorrowTask[T, R] {.raises.} =
  ## Start one worker, optionally paused before its first chunk.
  ## Each nonfinal chunk yields until resumed, cancelled or drained.
  let phase = if paused: taskPaused else: taskRunning
  let cell = ReadOwner[T, R, openArray[T]](loan: source, reduce: reduce, size: chunkSize,
    progress: BorrowProgress[R](phase: phase, value: initial, processed: 0))
  proc start(p: pointer) {.nimcall.} =
    let shared = cast[ptr ReadCell[T, R, openArray[T]]](p)
    readChunks(shared, shared.loan)
  launch(cell, start)
  result = BorrowTask[T, R](loan: source, owner: cell)

proc startOwned*[T, R: TaskScalar](source: sink seq[T]; initial: R;
    reduce: BorrowReducer[T, R]; chunkSize: int; paused = false): OwnedTask[T, R] {.raises.} =
  ## Transfer ownership when the task must outlive the original scope.
  let phase = if paused: taskPaused else: taskRunning
  let loan: seq[T] = @[]
  let cell = ReadOwner[T, R, seq[T]](loan: source, reduce: reduce, size: chunkSize,
    progress: BorrowProgress[R](phase: phase, value: initial, processed: 0))
  proc start(p: pointer) {.nimcall.} =
    let shared = cast[ptr ReadCell[T, R, seq[T]]](p)
    readChunks(shared, shared.loan.toOpenArray())
  launch(cell, start)
  result = OwnedTask[T, R](loan: loan, owner: cell)

proc poolChunk[T, R: TaskScalar; L](cell: ptr ReadCell[T, R, L]; input: openArray[T];
                                   lock: var Lock): bool =
  # The checkpoint is exactly (processed, value). It lives in the task
  # between steps, so a resumed step can run on a different worker.
  let first = cell.progress.processed
  let next = first + min(cell.size, input.len - first)
  if first < next:
    let acc = cell.progress.value
    release(lock)
    let value = cell.reduce(input.toOpenArray(first, next - 1), acc)
    acquire(lock)
    cell.progress.processed = next
    cell.progress.value = value
  result = next == input.len

proc submit[T, R, L](cell: ReadOwner[T, R, L]; pool: BorrowPool; step: ChunkProc;
                     paused: bool) {.raises.} =
  let s = pool.state
  if s == nil or s.closed or cell.size <= 0: raise ValueError
  let job = PoolTicket(state: s, data: addr cell[], phase: addr cell.progress.phase,
                       step: step)
  cell.ticket = job
  if not paused:
    acquire(s.lock)
    enqueue(addr s[], addr job[])
    release(s.lock)

proc submitBorrowed*[T, R: TaskScalar](source: openArray[T]; pool: BorrowPool;
    initial: R; reduce: BorrowReducer[T, R]; chunkSize: int;
    paused = false): BorrowTask[T, R] {.raises.} =
  ## Keep source loaned to the returned handle. Pause after each nonfinal
  ## chunk, releasing the worker for another job.
  let cell = ReadOwner[T, R, openArray[T]](loan: source, reduce: reduce, size: chunkSize,
    progress: BorrowProgress[R](phase: taskPaused, value: initial, processed: 0))
  proc step(p: pointer; lock: var Lock): bool {.nimcall.} =
    let shared = cast[ptr ReadCell[T, R, openArray[T]]](p)
    result = poolChunk(shared, shared.loan, lock)
  submit(cell, pool, step, paused)
  result = BorrowTask[T, R](loan: source, owner: cell)

proc submitOwned*[T, R: TaskScalar](source: sink seq[T]; pool: BorrowPool;
    initial: R; reduce: BorrowReducer[T, R]; chunkSize: int;
    paused = false): OwnedTask[T, R] {.raises.} =
  ## Transfer a sequence to a pooled task. No loan on the caller remains.
  let loan: seq[T] = @[]
  let cell = ReadOwner[T, R, seq[T]](loan: source, reduce: reduce, size: chunkSize,
    progress: BorrowProgress[R](phase: taskPaused, value: initial, processed: 0))
  proc step(p: pointer; lock: var Lock): bool {.nimcall.} =
    let shared = cast[ptr ReadCell[T, R, seq[T]]](p)
    result = poolChunk(shared, shared.loan.toOpenArray(), lock)
  submit(cell, pool, step, paused)
  result = OwnedTask[T, R](loan: loan, owner: cell)

proc snapshot[T, R, L](cell: ReadOwner[T, R, L]; waitForPause: bool): BorrowProgress[R] =
  let job = cell.ticket
  if job != nil:
    if isClosed(job): return cell.progress
    let s = job.state
    acquire(s.lock)
    while waitForPause and cell.progress.phase == taskRunning: wait(s.changed, s.lock)
    result = cell.progress
    release(s.lock)
  else:
    acquire(cell.lock)
    while waitForPause and cell.progress.phase == taskRunning: wait(cell.changed, cell.lock)
    result = cell.progress
    release(cell.lock)

proc pollBorrowed*[T, R, L](task: ReadTask[T, R, L]): BorrowProgress[R] =
  let cell = task.owner
  doAssert cell != nil
  result = snapshot(cell, false)

proc waitBorrowed*[T, R, L](task: ReadTask[T, R, L]): BorrowProgress[R] =
  ## Wait for the next pause or the terminal status.
  let cell = task.owner
  doAssert cell != nil
  result = snapshot(cell, true)

proc resumeBorrowed*[T, R, L](task: ReadTask[T, R, L]): bool =
  let cell = task.owner
  doAssert cell != nil
  let job = cell.ticket
  if job != nil:
    if isClosed(job): return false
    let s = job.state
    acquire(s.lock)
    result = cell.progress.phase == taskPaused and not job.stop
    if result: enqueue(addr s[], addr job[])
    release(s.lock)
    return
  acquire(cell.lock)
  result = cell.progress.phase == taskPaused and not cell.stop
  if result:
    cell.progress.phase = taskRunning
    signal(cell.changed)
  release(cell.lock)

proc cancelBorrowed*[T, R, L](task: ReadTask[T, R, L]): bool =
  ## Cooperative cancellation takes effect at a chunk boundary.
  let cell = task.owner
  doAssert cell != nil
  let job = cell.ticket
  if job != nil:
    if isClosed(job): return false
    let s = job.state
    acquire(s.lock)
    result = cancelLocked(job)
    release(s.lock)
    return
  acquire(cell.lock)
  result = not cell.stop and cell.progress.phase in {taskPaused, taskRunning}
  if result:
    cell.stop = true
    if cell.progress.phase == taskPaused: cell.progress.phase = taskRunning
    signal(cell.changed)
  release(cell.lock)

proc finishBorrowed*[T, R, L](task: var ReadTask[T, R, L]): BorrowProgress[R] =
  ## Drain any remaining chunks unless already cancelled. Repeated joins
  ## return the same result. Access to the owner resumes on scope exit.
  let cell = task.owner
  doAssert cell != nil
  settle(cell, false)
  result = cell.progress
