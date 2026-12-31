# If you pick one column, are the others still locked?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/03-core)

**No. The loan stays with the paths that the picked view can come from.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  var selected: seq[int] = @[]
  block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    for sample in channels[index].samples:
      selected.add sample
  faulty.add 1
  times.add 300
  echo "channel ", index, " last ", selected[1], " ticks ", times.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
channel 0 last 12 ticks 3
channel 1 last 22 ticks 3
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc display(index: int) =
  var faulty = @[0, 0]
  var repaired = @[11, 12]
  var other = @[21, 22]
  var times = @[100, 200]
  let selected = block:
    var channels = [Channel(samples: faulty, times: times),
                    Channel(samples: other, times: times)]
    channels[0].samples = repaired
    channels[index].samples
  faulty.add 1
  times.add 300
  when defined(borrowConflict):
    repaired.add 13  # rejected
  echo "channel ", index, " last ", selected[1], " ticks ", times.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/03-core/step2.nim(28, 5) Error: 'repaired' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

Every place in the array and every field has its own list of owners. `channels[index]` is only known when the program runs, so the result keeps the owners of `samples` in all channels, `repaired` and `other`. The owner of `times` is not among them.

## Where it ends

- With an index that is not a constant, both `repaired` and `other` stay lent, although only one is read.
- `faulty` is free only because its place in the array was assigned again.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Could `other.add 23` stand beside `faulty.add 1`?
<details><summary>Answer</summary>No. <code>index</code> may be 1, and then <code>selected</code> reads <code>other</code>.</details>

2. What if the line with `repaired` were missing?
<details><summary>Answer</summary>Then <code>faulty</code> would still be lent, and <code>faulty.add 1</code> refused.</details>

3. Why is `times` lent at all at first?
<details><summary>Answer</summary>The channels in the block have a view of it. It ends with the block.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 03-core 2
examples/borrow/try.sh reject 03-core
```
