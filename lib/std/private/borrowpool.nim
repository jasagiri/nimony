## Included by std/borrowtasks. One owner thread controls the pool and all
## handles. The workers never copy a reference, a sequence or a task handle.
type
  ChunkProc = proc (data: pointer; lock: var Lock): bool {.nimcall.}
  PoolState = object
    lock: Lock
    ready, changed: Cond
    first, last: nil ptr Ticket
    stopping, closed: bool
    workers: seq[RawThread]
    started: int
  PoolOwner = ref PoolState
  BorrowPool* = object
    ## Move-only owner of a fixed number of reusable worker threads.
    state: nil PoolOwner
  Ticket = object
    # The task owns both this node and its stable data. The FIFO and a
    # running worker hold only temporary pointers. Destruction unlinks
    # queued nodes and waits for a running step before freeing either one.
    state: PoolOwner
    data: pointer
    phase: ptr BorrowPhase
    step: ChunkProc
    prev, next: nil ptr Ticket
    queued, drain, stop: bool
  PoolTicket = ref Ticket

proc `=copy`(dest: var BorrowPool; src: BorrowPool) {.error.}
proc `=dup`(src: BorrowPool): BorrowPool {.error.}

func `=wasMoved`(pool: var BorrowPool) {.nodestroy, inline.} =
  `=wasMoved`(pool.state)

proc enqueue(s: ptr PoolState; job: ptr Ticket) =
  # All queue and phase transitions are under s.lock.
  let last = s.last
  job.prev = last
  job.next = nil
  if last == nil: s.first = job
  else: last.next = job
  s.last = job
  job.queued = true
  job.phase[] = taskRunning
  signal(s.ready)

proc unlink(s: ptr PoolState; job: ptr Ticket) =
  let prev = job.prev
  let next = job.next
  if prev == nil: s.first = next
  else: prev.next = next
  if next == nil: s.last = prev
  else: next.prev = prev
  job.prev = nil
  job.next = nil
  job.queued = false

proc poolWorker(p: pointer) {.nimcall.} =
  let s = cast[ptr PoolState](p)
  acquire(s.lock)
  while not s.stopping:
    let job = s.first
    if job == nil:
      wait(s.ready, s.lock)
    else:
      unlink(s, job)
      # The step releases the lock only for the pure reducer. The job
      # remains running until it republishes under the same lock.
      let done = job.step(job.data, s.lock)
      if job.stop or s.stopping: job.phase[] = taskCancelled
      elif done: job.phase[] = taskCompleted
      elif job.drain: enqueue(s, job)
      else: job.phase[] = taskPaused
      broadcast(s.changed)
  release(s.lock)

proc stopWorkers(s: PoolOwner) =
  if s.closed: return
  acquire(s.lock)
  s.stopping = true
  while true:
    let job = s.first
    if job == nil: break
    unlink(addr s[], job)
    job.phase[] = taskCancelled
  broadcast(s.ready)
  release(s.lock)
  # RawThread.create retains the address of each slot until join.
  for i in 0 ..< s.started: join(s.workers[i])
  s.started = 0
  s.workers.setLen(0)
  s.closed = true
  deinitCond(s.changed)
  deinitCond(s.ready)
  deinitLock(s.lock)

proc shutdown*(pool: BorrowPool) =
  ## Cancel pending and paused jobs and join all workers. A chunk already
  ## executing may publish its result. Repeated shutdown is harmless.
  let s = pool.state
  if s != nil: stopWorkers(s)

proc `=destroy`(pool: BorrowPool) {.sideEffect.} =
  shutdown(pool)
  `=destroy`(pool.state)

proc newBorrowPool*(workerCount: int): BorrowPool {.raises.} =
  ## Either start exactly workerCount threads or join those already started
  ## and propagate the creation error. There is no caller-runs fallback.
  if workerCount <= 0: raise ValueError
  let s = PoolOwner()
  s.workers.setLen(workerCount)
  initLock(s.lock)
  initCond(s.ready)
  initCond(s.changed)
  try:
    for i in 0 ..< workerCount:
      create(s.workers[i], poolWorker, addr s[])
      inc s.started
  except:
    stopWorkers(s)
    raise
  result = BorrowPool(state: s)

proc workerCount*(pool: BorrowPool): int =
  ## Number of live workers. Zero after shutdown.
  let s = pool.state
  if s != nil: result = s.started
  else: result = 0

proc isClosed(job: PoolTicket): bool =
  # Only the controlling thread closes the pool. A parked job is in no
  # queue and holds no worker. Its handle retains the closed state, so it
  # can observe cancellation even after the pool itself has been dropped.
  result = job.state.closed
  if result and job.phase[] == taskPaused: job.phase[] = taskCancelled

proc cancelLocked(job: PoolTicket): bool =
  result = not job.stop and job.phase[] in {taskPaused, taskRunning}
  if result:
    job.stop = true
    if job.queued:
      unlink(addr job.state[], addr job[])
      job.phase[] = taskCancelled
    elif job.phase[] == taskPaused:
      job.phase[] = taskCancelled
    # Otherwise a worker owns the step. It observes stop before requeuing.

proc settleJob(job: PoolTicket; cancel: bool) =
  if isClosed(job): return
  let s = job.state
  acquire(s.lock)
  if cancel:
    discard cancelLocked(job)
  elif not job.stop:
    job.drain = true
    if job.phase[] == taskPaused: enqueue(addr s[], addr job[])
  while job.phase[] == taskRunning: wait(s.changed, s.lock)
  release(s.lock)
