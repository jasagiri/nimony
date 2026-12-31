## Scoped, mutable access to consecutive elements of a sequence or array.
## Region indices start at zero even if the underlying array does not.
## A nested block returns full access to the parent.

import std/assertions

type
  MutRegion*[T] = object
    ## A non-copyable handle. Only its owner or an active child can write
    ## through it. The backing view stays private.
    data: MutOpenArray[T]

proc `=copy`[T](dest: var MutRegion[T]; src: MutRegion[T]) {.error.}
proc `=dup`[T](src: MutRegion[T]): MutRegion[T] {.error.}

func borrowMut*[T](s: var seq[T]): MutRegion[T] {.establishesBorrow.} =
  ## Borrow all of s. The sequence may grow again after the region dies.
  MutRegion[T](data: s.toMutOpenArray())

func borrowMut*[I, T](a: var array[I, T]): MutRegion[T] {.establishesBorrow.} =
  ## Borrow all of a, with index zero corresponding to low(a).
  MutRegion[T](data: a.toMutOpenArray())

func len*[T](r: MutRegion[T]): int {.inline.} =
  r.data.len

func `[]`*[T](r: MutRegion[T]; i: int): lent T {.inline.} =
  doAssert i >= 0 and i < r.len, "region index out of bounds"
  r.data[i]

proc `[]=`*[T](r: var MutRegion[T]; i: int; value: sink T) {.inline.} =
  doAssert i >= 0 and i < r.len, "region index out of bounds"
  r.data[i] = value

func regionPart[T](data: MutOpenArray[T]; first, past: int): MutRegion[T] =
  # Callers check the half-open range first. Canonicalize empty views
  # to start at zero, including when the buffer itself is empty.
  if first == past: return MutRegion[T](data: data.toMutOpenArray(0, -1))
  MutRegion[T](data: data.toMutOpenArray(first, past - 1))

func reborrow*[T](r: var MutRegion[T]; first, past: int): MutRegion[T] {.establishesBorrow.} =
  ## Temporarily borrow [first, past). Overlapping writes through r must
  ## wait for the child to die. Invalid boundaries fail even in danger mode.
  doAssert first >= 0 and first <= past and past <= r.len, "invalid region interval"
  regionPart(r.data, first, past)

type
  SplitRegions*[T] = object
    ## Two non-overlapping regions. Both keep the original borrow.
    left*, right*: MutRegion[T]

func partition[T](data: MutOpenArray[T]; k: int): SplitRegions[T] =
  doAssert k >= 0 and k <= data.len, "split index out of bounds"
  SplitRegions[T](left: regionPart(data, 0, k),
                  right: regionPart(data, k, data.len))

func splitAtMut*[T](r: var MutRegion[T]; k: int): SplitRegions[T] {.establishesBorrow.} =
  ## Borrow [0, k) and [k, len) together. Either side can be empty.
  partition(r.data, k)

func splitAtMut*[T](s: var seq[T]; k: int): SplitRegions[T] {.establishesBorrow.} =
  ## Borrow [0, k) and [k, len) of the sequence.
  partition(s.toMutOpenArray(), k)

func splitAtMut*[I, T](a: var array[I, T]; k: int): SplitRegions[T] {.establishesBorrow.} =
  ## Split by position. For arrays with a nonzero low bound, k is still
  ## the number of elements on the left.
  partition(a.toMutOpenArray(), k)
