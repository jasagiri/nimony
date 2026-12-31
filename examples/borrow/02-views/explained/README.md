# Can an object keep a view instead of a copy?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/02-views)

**Yes. The compiler follows the view into the object, out of the proc that made it, and into the next assignment.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  var screen = Display(current: decode(previous))
  screen.current = decode(buffer)
  previous.add 9
  buffer.add 8
  report(screen.current)
  echo "buffer length ", buffer.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
channel 7 total 42
buffer length 5
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc receive() =
  var previous = @[6, 10]
  var buffer = @[7, 12, 14, 16]
  block:
    var screen = Display(current: decode(previous))
    screen.current = decode(buffer)
    previous.add 9
    when defined(borrowConflict):
      buffer.add 8  # rejected
    report(screen.current)
  buffer.add 8
  echo "buffer length ", buffer.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/02-views/step2.nim(36, 7) Error: 'buffer' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

`decode` returns a `Packet` with a view in it. The checker knows that this view leads into the argument, so the loan moves with the packet: into `screen`, two objects deep. When the packet is replaced, `previous` is free at once.

## Where it ends

- The object cannot outlive the buffer: returning `screen` from `receive` is refused.
- Which argument a result reads from is a fixed rule here. Naming it is what 05 adds.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why is `previous.add 9` accepted inside the block?
<details><summary>Answer</summary>The display was switched to <code>buffer</code>, so no view of <code>previous</code> is left.</details>

2. What does the switch itself copy?
<details><summary>Answer</summary>A channel number, an address and a length. None of the samples.</details>

3. Would it help to call `buffer.add 8` through another proc?
<details><summary>Answer</summary>No. Passing <code>buffer</code> as <code>var</code> counts as a change.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 02-views 2
examples/borrow/try.sh reject 02-views
```
