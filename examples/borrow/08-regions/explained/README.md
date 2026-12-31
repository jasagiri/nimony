# How can two procs change one array at the same time?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/08-regions)

**Ask for both parts at once. You get them only if their bounds are valid and they do not overlap.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Check by hand

Step 1 copies nothing, but every bound is checked by hand and `strip` is open to every line.

<!-- source: ../step1.nim -->
```nim
proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  if stop < 0 or stop > strip.len or start < 0 or start > strip.len:
    status = "invalid"
  elif stop > start:
    status = "overlap"
  else:
    for i in 0 ..< stop: strip[i] = 1
    for i in start ..< strip.len: strip[i] = 2
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
lit 110222
lit 111222
overlap 000000
invalid 000000
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc light(stop, start: int) =
  var strip = [0, 0, 0, 0, 0, 0]
  var status = "lit"
  block:
    var zones = strip.tryBorrowDisjoint([(0, stop), (start, strip.len)])
    case zones.status
    of regionsReady:
      paint(zones.parts[0], zones.parts[1])
      when defined(borrowConflict):
        strip[0] = 3  # rejected
    of overlappingRegions: status = "overlap"
    of invalidBounds: status = "invalid"
  echo status, " ", strip[0], strip[1], strip[2], strip[3], strip[4], strip[5]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/08-regions/step2.nim(24, 9) Error: 'strip' is borrowed and cannot be mutated [in code expanded from lib/std/system.nim(39, 4)] [pass --verbose for the Final IR]
```

## Why this is safe

The bounds are only known when the program runs, so they are checked there, before anything is lent. After that check the parts cannot meet: a `MutRegion` knows its length, and an index outside of it stops the program.

## Where it ends

- The status must be looked at. In the failed cases `parts` is empty.
- For a cut at one place, `splitAtMut` in 21 is shorter.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What does `light(4, 2)` print, and what is in the strip?
<details><summary>Answer</summary><code>overlap 000000</code>. Not a single lamp was switched on.</details>

2. Do (0, 3) and (3, 6) overlap?
<details><summary>Answer</summary>No. The second number is the first position that is not included.</details>

3. Why are the zones a `var`?
<details><summary>Answer</summary><code>paint</code> writes through them, and a region only allows that to its owner.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 08-regions 2
examples/borrow/try.sh reject 08-regions
```
