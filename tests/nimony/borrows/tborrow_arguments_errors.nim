# A mutable formal still designates storage when a var result or a
# descriptor is passed directly. These calls only test static diagnostics.
proc update(x: var string; y: string) = discard
proc both(x, y: var string) = discard
proc view(x: var openArray[string]; y: string) = discard
proc first(x: var seq[string]): var string = result = x[0]
proc identity(x: var seq[string]): var seq[string] = result = x
proc whole(x: var seq[string]; y: string) = discard

proc direct(i: int) =
  var a = @["a", "b"]
  update(a[0], a[0])
  update(first(a), a[0])
  update(a[0], first(a))
  both(a[0], a[i])
  view(a, a[0])
  whole(identity(a), a[i])

proc characters() =
  var s = "sample"
  for c in s:
    s.add c

direct(0)
characters()
