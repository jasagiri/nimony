# Can a proc write to one element while it reads another?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/12-forwarding)

**Yes, if the compiler can see that the two are different elements. `fields[0]` and `fields[1]` are.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc ship() =
  var fields = @["draft", "Mina"]
  let savedName = fields[1]
  writeLabel(fields[0], savedName)
  echo fields[0]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
To Mina
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc ship() =
  var fields = @["draft", "Mina"]
  when defined(borrowConflict):
    writeLabel(label(fields), fields[0])  # rejected
  else:
    writeLabel(fields[0], fields[1])
  echo fields[0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/12-forwarding/step2.nim(22, 16) Error: mutable argument aliases with immutable parameter [pass --verbose for the Final IR]
```

## Why this is safe

`writeLabel` empties its destination before it reads the name. If both were one string, the name would be lost. So the arguments of a call are compared: a place that is written must not be one that is read. `label` returns the first field, which the checker finds out from its signature.

## Where it ends

- Two indexes that are variables are taken for the same element, unless the compiler can prove that they differ.
- When in doubt, copy the name first, like step 1.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Would `writeLabel(fields[1], fields[1])` be accepted?
<details><summary>Answer</summary>No. It writes and reads the same element.</details>

2. How many copies of the name does step 2 make?
<details><summary>Answer</summary>Only the one that is wanted: into the label.</details>

3. What would go wrong if the refused line ran?
<details><summary>Answer</summary>The text would be overwritten by "To " before it is read.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 12-forwarding 2
examples/borrow/try.sh reject 12-forwarding
```
