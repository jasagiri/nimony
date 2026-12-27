#
#           nifexec — the "execute" step of the native backend
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this distribution.
#

## Which versions of a stopped program nothing leads to any more, so that others can
## have their place.
##
## The code of a version is reached from its own code, by a jump from an older
## version, or by an address the program holds. So it is out of use when no register, no
## stack and no word of memory points into it, and no version that stays has a jump that
## ends in it. A jump that only passes through it can go on to where it ends.
##
## The version the program was started with is not among them: it is part of the image.

import std / [tables, algorithm, strutils]
import moves

type
  Version* = object
    first*, last*: uint64            ## its code and constants
    consts*: seq[(uint64, uint64)]   ## first and last of what it has among the globals
  Loop* = object
    ## Who comes to the start of this one goes on with the one that is entered at `next`.
    ## `enter`: where this one is entered.
    enter*, start*, stop*, next*: uint64
    generation*: int                 ## of the version that `next` belongs to
  Usage* = object
    spans: seq[(uint64, uint64, int)]     ## first, last and version, by address
    low, high: uint64
    used*: seq[bool]

proc initUsage*(versions: seq[Version]): Usage =
  ## The last one is the one that runs.
  result = Usage(low: high(uint64), high: 0, used: newSeq[bool](versions.len))
  for i, v in versions:
    result.spans.add (v.first, v.last, i)
    for (first, last) in v.consts: result.spans.add (first, last, i)
  result.spans.sort
  for (first, last, _) in result.spans:
    result.low = min(result.low, first)
    result.high = max(result.high, last)
  if versions.len > 0: result.used[^1] = true

proc versionAt*(u: Usage; address: uint64): int =
  ## -1: none of them.
  if address < u.low or address >= u.high: return -1
  var lo = 0
  var hi = u.spans.len
  while lo < hi:
    let mid = (lo + hi) div 2
    if u.spans[mid][0] <= address: lo = mid + 1
    else: hi = mid
  result = if lo > 0 and address < u.spans[lo-1][1]: u.spans[lo-1][2] else: -1

proc found*(u: var Usage; words: openArray[uint64]; at: uint64; hidden: openArray[(int, uint64)]) =
  ## `words` are values the program has, from the address `at` on if they are in memory, else
  ## that is 0. A constant of a version does not keep that version. Each word counts as the
  ## address it is and as those it hides: rotated right by a number, then `xor` another one.
  const AddressBits = 0x7FFF_FFFF_FFFF'u64    # the upper bits can be a signature of the rest
  if u.high <= u.low: return
  let low = u.low
  let size = u.high - low
  template look(shown: uint64; k: int) =
    let word = shown and AddressBits
    if word - low < size:
      let i = versionAt(u, word)
      if i >= 0 and not u.used[i] and (at == 0 or versionAt(u, at + uint64(k) * 8) != i): u.used[i] = true
  for k in 0 ..< words.len: look words[k], k
  for (bits, guard) in hidden:
    for k in 0 ..< words.len:
      let w = words[k]
      look ((w shr bits) or (w shl ((64 - bits) and 63))) xor guard, k

proc isUnused*(u: Usage; address: uint64): bool =
  let i = versionAt(u, address)
  result = i >= 0 and not u.used[i]

proc keepEnds*(u: var Usage; old: var seq[OldCode]; loops: var seq[Loop]): seq[(uint64, uint64)] =
  ## Once all words are `found`: also counts the versions that jumps end in, and takes the
  ## unused ones out of `old` and `loops`. The jumps that have to be written for that.
  var procs = initTable[uint64, int]()
  for i, o in old: procs[o.start] = i
  var entries = initTable[uint64, int]()
  for i, l in loops: entries[l.enter] = i
  proc lastProc(old: seq[OldCode]; at: uint64): uint64 =
    result = at
    while procs.hasKey(result) and old[procs[result]].next != 0: result = old[procs[result]].next
  proc lastLoop(loops: seq[Loop]; i: int): int =
    result = i
    while entries.hasKey(loops[result].next): result = entries[loops[result].next]
  var again = true
  while again:
    again = false
    template keep(address: uint64) =
      if isUnused(u, address):
        u.used[versionAt(u, address)] = true
        again = true
    for o in old:
      if o.next != 0 and not isUnused(u, o.start): keep lastProc(old, o.next)
    for i, l in loops:
      if not isUnused(u, l.start): keep loops[lastLoop(loops, i)].next
  result = @[]
  var keptProcs: seq[OldCode] = @[]
  for o in old:
    if isUnused(u, o.start): continue
    keptProcs.add o
    if o.next != 0 and isUnused(u, o.next):
      keptProcs[^1].next = lastProc(old, o.next)
      result.add (o.start, keptProcs[^1].next)
  var keptLoops: seq[Loop] = @[]
  for i, l in loops:
    if isUnused(u, l.start): continue
    keptLoops.add l
    if isUnused(u, l.next):
      let last = loops[lastLoop(loops, i)]
      keptLoops[^1].next = last.next
      keptLoops[^1].generation = last.generation
      result.add (l.start, last.next)
  old = keptProcs
  loops = keptLoops

type
  Room* = seq[(uint64, uint64)]
    ## The places that are free, by address.

proc size*(r: Room): uint64 =
  result = 0
  for (first, last) in r: result += last - first

proc give*(r: var Room; first, last: uint64) =
  ## Is free again.
  if first == last: return
  r.add (first, last)
  r.sort
  var merged: Room = @[]
  for (a, b) in r:
    if merged.len > 0 and merged[^1][1] == a: merged[^1][1] = b
    else: merged.add (a, b)
  r = merged

proc take*(r: var Room; first, last: uint64) =
  ## Is in use now; it is at the start of one of them.
  for i in 0 ..< r.len:
    if r[i][0] == first:
      r[i][0] = last
      if r[i][0] == r[i][1]: r.delete i
      return
  # The next version would overwrite this one.
  quit "nifexec: no place starts at 0x" & toHex(first)

proc place*(r: Room; wanted, tooSmall: uint64): int =
  ## The smallest one that has `wanted` bytes, else the largest one if it is larger than
  ## `tooSmall`, else -1.
  result = -1
  for i, (first, last) in r:
    if last - first >= wanted and (result < 0 or last - first < r[result][1] - r[result][0]): result = i
  if result < 0:
    for i, (first, last) in r:
      if last - first > tooSmall and (result < 0 or last - first > r[result][1] - r[result][0]): result = i
