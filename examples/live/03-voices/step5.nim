# Two versions side by side, both alive and both open to changes. Give the new one a
# name of its own and leave the old one in the source: each goes its own way. A loop that
# never returns stays as it is, so each round calls a proc, and that is what changes.
import std / [syncio, os, rawthreads, atomics, livereload]

var alto, bass = 0
var singers = 0
var threads {.noinit.}: array[3, RawThread]

proc altoVerse() = atomicStore(alto, 2)

proc singAlto(p: pointer) {.nimcall.} =
  while atomicLoad(bass) < 3:   # then the bass can do without it
    altoVerse()
    sleep 1
  atomicStore(alto, 0)

proc bassVerse() = atomicStore(bass, 3)

proc singBass(p: pointer) {.nimcall.} =
  while true:
    bassVerse()
    sleep 1

proc join(voice: int; sing: proc (p: pointer) {.nimcall.}) =
  {.cast(assumeSync).}:     # only the first thread uses these globals
    if singers < voice:
      singers = voice
      try: create threads[voice], sing, nil
      except: quit "no singer"

proc choir() =
  join 1, singAlto
  join 2, singBass
  echo "alto sings verse ", atomicLoad(alto), ", bass verse ", atomicLoad(bass)
  flushFile stdout

proc main() =
  while true:
    choir()
    sleep 30
    maybeHotCodeReload()

main()
