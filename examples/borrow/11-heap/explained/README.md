# Two names lead to one object. Which loan ends when you change its view through one of them?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/11-heap)

**Both see the new view, and the old buffer is free. The checker follows the object, not the name.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: copyFrame(previous))
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = copyFrame(current)

  previous[0] = 0
  current[0] = 0
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
before 10
desk 70 remote 70
recycled 0
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc switchFrame(fromDesk: bool) =
  var previous = @[10, 20]
  var current = @[70, 80]
  let screen = Screen(pixels: previous.toOpenArray())
  let controls = Controls(desk: screen, remote: screen)
  echo "before ", controls.desk.pixels[0]
  let selected = if fromDesk: controls.desk else: controls.remote
  selected.pixels = current.toOpenArray()

  previous[0] = 0
  when defined(borrowConflict):
    current[0] = 0  # rejected
  echo "desk ", controls.desk.pixels[0], " remote ", controls.remote.pixels[0]
  echo "recycled ", previous[0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/11-heap/step2.nim(29, 5) Error: 'current' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

Both branches of the `if` lead to the one object that was made here. So the assignment surely replaces its view, and nothing reads `previous` any more. If they could lead to different objects, the old loan would have to stay.

## Where it ends

- The object must be made in the same proc. For one that comes from outside, the compiler does not know who else has it.
- It cannot be stored where it outlives the buffers.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why does `desk` show 70 although `remote` was used?
<details><summary>Answer</summary>Both are the same <code>Screen</code>, there is only one <code>pixels</code>.</details>

2. What if `desk` and `remote` were two screens?
<details><summary>Answer</summary>One of them would still show <code>previous</code>, so changing it would be refused.</details>

3. Is this checked while the program runs?
<details><summary>Answer</summary>No, all of it happens while compiling.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 11-heap 2
examples/borrow/try.sh reject 11-heap
```
