# If you take one entry out of a table, is its owner free again?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/10-tables)

**Yes. The loan is kept per key, so deleting `local` frees `local` and nothing else.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, seq[int]]()
  board["local"] = snapshot(local)
  board["express"] = snapshot(express)

  board.del("local")
  local.add 50
  express.add 55
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len
  echo "express trains scheduled ", express.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
local trains 3
express trains on display 2
express trains scheduled 3
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc departures() =
  var local = @[10, 30]
  var express = @[15, 45]
  var board = initTable[string, openArray[int]]()
  board["local"] = local.toOpenArray()
  board["express"] = express.toOpenArray()

  board.del("local")
  local.add 50
  when defined(borrowConflict):
    express.add 55  # rejected
  echo "local trains ", local.len
  echo "express trains on display ", board.getOrQuit("express").len

  board.del("express")
  express.add 55
  echo "express trains scheduled ", express.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/10-tables/step2.nim(22, 5) Error: 'express' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

For the checker a key that is a constant is like a field: `board["local"]` and `board["express"]` are two places with their own owners. `del` empties one of them.

## Where it ends

- The keys must be constants. A key that is only known when the program runs can be any entry.
- The table cannot outlive any of its owners.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What if `board.del(name)` were called with a variable?
<details><summary>Answer</summary>Then no owner is freed, as it is not known which entry is gone.</details>

2. What does putting another view under `"local"` do?
<details><summary>Answer</summary><code>local</code> is free, and the new owner is lent.</details>

3. How many departure times does the board of step 2 hold?
<details><summary>Answer</summary>None. It holds two addresses and two lengths.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 10-tables 2
examples/borrow/try.sh reject 10-tables
```
