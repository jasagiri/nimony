# Copy the handle, never the observed element.
import std/[borrowed, syncio]

type
  Sample = object
    value: int
  Cursor = object
    sample: Borrowed[Sample]

proc `=destroy`(x: Sample) = discard
proc `=wasMoved`(x: var Sample) = x.value = 0
proc `=copy`(d: var Sample; s: Sample) {.error.}
proc `=dup`(s: Sample): Sample {.error.}

func observe(source: Scalar[Sample]): Cursor {.noinline.} =
  Cursor(sample: source.borrow)

proc run =
  var cell = initScalar(Sample(value: 42))
  block:
    let reader = observe(cell)
    let copy = reader
    echo copy.sample.get.value
  cell = initScalar(Sample(value: 7))
  echo cell.borrow.get.value

  var samples = [Sample(value: 10), Sample(value: 20)]
  var more = @[30, 40, 50]
  block:
    let part = samples.toOpenArray(1, 1)
    let reader = Cursor(sample: part.borrowAt(0))
    echo reader.sample.get.value
    echo borrowAt(more, 2).get
  more.add 60
  let empty: seq[int] = @[]
  echo empty.borrowAt(0).hasValue
  echo more.borrowAt(-1).hasValue
  echo more.borrowAt(more.len).hasValue
  echo more.borrowAt(high(int)).hasValue
  echo more.borrowAt(3).hasValue

run()
