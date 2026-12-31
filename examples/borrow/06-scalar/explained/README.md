# What do you get when the element you want to look at may not be there?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/06-scalar)

**A `Borrowed[T]`: a view of one element that can also be empty.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc run() =
  var frames = @[Frame(number: 1, pixels: [5, 6, 7, 8]),
                 Frame(number: 2, pixels: [42, 43, 44, 45])]
  show(frames, 1)
  show(frames, 2)
  frames.add Frame(number: 3, pixels: [9, 10, 11, 12])
  echo "frames ", frames.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
frame 2, first pixel 42
missing index 2
frames 3
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc show(frames: var seq[Frame]; index: int) =
  let preview = Preview(frame: frames.borrowAt(index))
  if not preview.frame.hasValue:
    echo "missing index ", index
    return
  when defined(borrowConflict):
    frames.add Frame(number: 3, pixels: [9, 10, 11, 12])  # rejected
  echo "frame ", preview.frame.get.number, ", first pixel ", preview.frame.get.pixels[0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/06-scalar/step2.nim(23, 5) Error: 'frames' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

`borrowAt` makes a view of zero or one element. An index outside the list gives the empty one instead of an error. The view can be a field, so `Preview` holds a frame without owning it.

## Where it ends

- It is read-only. To change an element through a handle, see 07.
- `get` on an empty one stops the program. Check `hasValue` first.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why does `show` take `var seq[Frame]` in step 2?
<details><summary>Answer</summary>Only so that the refused line can stand there. Reading needs no <code>var</code>.</details>

2. Is the list lent if `index` is out of range?
<details><summary>Answer</summary>Yes. The compiler does not know the index, so it assumes a view.</details>

3. When does `run` get to add the third frame?
<details><summary>Answer</summary>After <code>show</code> has returned, as the preview is gone then.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 06-scalar 2
examples/borrow/try.sh reject 06-scalar
```
