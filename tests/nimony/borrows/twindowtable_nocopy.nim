import std/[windowtables, assertions]

type Sample = object
  reading: int

proc `=destroy`(x: Sample) = discard
proc `=wasMoved`(x: var Sample) = x.reading = 0
proc `=copy`(dest: var Sample; src: Sample) {.error.}
proc `=dup`(src: Sample): Sample {.error.}

proc noElementCopy =
  var data = [Sample(reading: 14), Sample(reading: 15)]
  block:
    var t = initWindowTable[int, Sample](data)
    doAssert t.put(0, 1, 2)
    block:
      let part = t.getWindow(0)
      doAssert part[0].reading == 15
    for k, part in t.pairs:
      doAssert part[0].reading == 15
  data[1].reading = 7
  doAssert data[1].reading == 7

noElementCopy()
