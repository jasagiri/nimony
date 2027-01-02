## An optional read-only view of one element of a contiguous container.

type
  Borrowed*[T] = object
    ## A copy of this value shares the borrow. Empty handles have no readable element.
    slot: openArray[T]

func hasValue*[T](b: Borrowed[T]): bool {.inline.} =
  b.slot.len == 1

func borrowAt*[T](source: openArray[T]; index: int): Borrowed[T] {.inline.} =
  ## Select a zero-based position. An out-of-range index produces an empty
  ## handle. The source remains borrowed for the handle's lifetime.
  if index >= 0 and index < source.len:
    result = Borrowed[T](slot: source.toOpenArray(index, index))
  else:
    result = Borrowed[T](slot: source.toOpenArray(0, -1))

proc get*[T](b: Borrowed[T]): lent T {.inline.} =
  ## Read the selected element without copying it. An empty handle panics.
  if not b.hasValue: panic "cannot read an empty Borrowed"
  b.slot[0]

type
  Scalar*[T] = object
    ## Owns one value inline. A one-element array supplies the storage so
    ## borrowing follows the ordinary checked array-to-view conversion.
    cell: array[1, T]

func initScalar*[T](value: sink T): Scalar[T] {.inline.} =
  Scalar[T](cell: [value])

func borrow*[T](source: Scalar[T]): Borrowed[T] {.inline.} =
  ## Borrow the value in an inline cell without moving its owner.
  Borrowed[T](slot: source.cell.toOpenArray())
