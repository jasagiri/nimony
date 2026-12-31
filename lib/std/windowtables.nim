## Associate keys with read-only windows in one borrowed buffer.
## The index owns only the keys and integer boundaries.
import std/[assertions, tables]

type
  Bounds = object
    first, past: int
  WindowTable*[K, T] = object
    source: openArray[T]
    index: Table[K, Bounds]

func initWindowTable*[K, T](source: openArray[T]): WindowTable[K, T] {.establishesBorrow.} =
  WindowTable[K, T](source: source, index: initTable[K, Bounds]())

func len*[K, T](t: WindowTable[K, T]): int {.inline.} =
  t.index.len

func contains*[K: Keyable, T](t: WindowTable[K, T]; key: K): bool =
  key in t.index

proc put*[K: Keyable, T](t: var WindowTable[K, T]; key: sink K; first, past: int): bool =
  ## Insert or replace [first, past). Invalid bounds leave the index unchanged.
  if first < 0 or past < first or past > t.source.len: return false
  t.index[key] = Bounds(first: first, past: past)
  result = true

proc del*[K: Keyable, T](t: var WindowTable[K, T]; key: K) =
  ## Removing a missing key has no effect.
  t.index.del key

func window[T](source: openArray[T]; b: Bounds): openArray[T] =
  if b.first == b.past: return source.toOpenArray(0, -1)
  source.toOpenArray(b.first, b.past - 1)

func getWindow*[K: Keyable, T](t: WindowTable[K, T]; key: K): openArray[T] {.establishesBorrow.} =
  ## Use contains to test for missing keys first.
  doAssert key in t.index, "missing window key"
  window(t.source, t.index.getOrQuit(key))

iterator pairs*[K, T](t: WindowTable[K, T]): (lent K, openArray[T]) =
  for key, b in t.index.pairs:
    yield (key, window(t.source, b))
