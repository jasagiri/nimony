# A parked frame owns its input. The local view survives a suspend and
# is gone before the frame resizes the buffer. Drive on a single thread.
import std/syncio

type Job = ref object
  resume: Continuation
  cancelled: bool
  total, cleaned: int

proc read(job: Job; input: sink seq[int]) {.passive.} =
  var items = input
  defer: inc job.cleaned
  block:
    let v = items.toOpenArray()
    job.total += v[0]
    job.resume = delay()
    suspend()
    if job.cancelled: return
    job.total += v[1]
  items.add 30
  job.total += items[2]

proc drive(c: Continuation): Continuation =
  result = c
  while not result.stopping: result = advance(result)

proc wake(job: Job; cancel: bool): bool =
  let next = job.resume
  if next.stopping: return false
  job.resume = Continuation(fn: nil, env: nil)
  job.cancelled = cancel
  result = drive(next).finished

proc run(cancel: bool) =
  let job = Job()
  let stopped = drive(delay read(job, @[10, 20]))
  echo stopped.parked, " ", job.total, " ", job.cleaned
  let done = wake(job, cancel)
  echo done, " ", job.total, " ", job.cleaned
  let again = wake(job, cancel)
  echo again, " ", job.cleaned

run(false)
run(true)
