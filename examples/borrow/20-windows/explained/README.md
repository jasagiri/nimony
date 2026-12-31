# How do you name parts of a list without copying them?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/20-windows)

**With a `WindowTable`. It borrows the list once and keeps only positions.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc play() =
  var levels = @[3, 5, 8, 2, 9]
  var passages = initTable[string, seq[int]]()
  passages["intro"] = @[levels[0], levels[1]]
  passages["solo"] = @[levels[2], levels[3], levels[4]]
  levels.add 4
  let solo = passages.getOrQuit("solo")
  echo "solo ", solo.len, " levels, starts at ", solo[0]
  echo "recorded ", levels.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
solo 3 levels, starts at 8
recorded 6
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc play() =
  var levels = @[3, 5, 8, 2, 9]
  block:
    var passages = initWindowTable[string, int](levels)
    if not passages.put("intro", 0, 2) or not passages.put("solo", 2, 5):
      echo "no such passage"
    when defined(borrowConflict):
      levels.add 4  # rejected
    let solo = passages.getWindow("solo")
    echo "solo ", solo.len, " levels, starts at ", solo[0]
  levels.add 4
  echo "recorded ", levels.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/20-windows/step2.nim(19, 7) Error: 'levels' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The view of the recording is a field of the table, so the table is a view, too. The windows are cut from it when you ask for them. That is why entries can be added and removed, but the list cannot change under them.

## Where it ends

- All windows are parts of one list. For views of several lists see 10.
- `getWindow` with an unknown name stops the program. `put` returns `false` for bounds that do not fit.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What does `put("solo", 2, 9)` do?
<details><summary>Answer</summary>It returns <code>false</code> and leaves the table as it was.</details>

2. Is `levels` free after `passages.del "intro"` and `del "solo"`?
<details><summary>Answer</summary>No. The table itself has the view, also when it is empty.</details>

3. What does an entry cost?
<details><summary>Answer</summary>Its name and two numbers, no matter how long the passage is.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 20-windows 2
examples/borrow/try.sh reject 20-windows
```
