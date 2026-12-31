# Can two people work on two parts of a list that they reach through a pointer?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/16-pointer-slices)

**Yes, if the parts are apart and lead to the same list. The pointer may be moved in between.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Work on copies

Step 1 works on two copies and writes both back.

<!-- source: ../step1.nim -->
```nim
proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var front = [plan[0], plan[1]]
  var back = [plan[2], plan[3]]
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
    plan[i] = front[i]
    plan[i + 2] = back[i]
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", waiting[0]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
front 11 12
back 21 22
waiting 99
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc renumber() =
  var plan = @[1, 2, 1, 2]
  var waiting = @[99]
  var desk = addr plan
  let coach = desk
  let front = desk[].toMutOpenArray(0, 1)
  desk = addr waiting
  when defined(borrowConflict):
    let back = coach[].toMutOpenArray(1, 3)  # rejected
  else:
    let back = coach[].toMutOpenArray(2, 3)
  for i in 0 .. 1:
    front[i] += 10
    back[i] += 20
  echo "front ", plan[0], " ", plan[1]
  echo "back ", plan[2], " ", plan[3]
  echo "waiting ", desk[][0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/16-pointer-slices/step2.nim(21, 16) Error: 'plan' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

To compare two slices, the checker first asks whether they belong to the same list. `coach` was copied from `desk` before it moved, so both slices are parts of `plan`. Then 0 to 1 and 2 to 3 are compared like in 09.

## Where it ends

- The bounds must be provable while compiling.
- It needs `{.feature: "lastViewRead".}`.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why is `waiting` not lent?
<details><summary>Answer</summary>No view of it was made; <code>desk</code> only leads there.</details>

2. Would `desk[].toMutOpenArray(0, 0)` be accepted after the move?
<details><summary>Answer</summary>Yes. That is <code>waiting</code>, another list.</details>

3. Where do the changes end up?
<details><summary>Answer</summary>In <code>plan</code> itself. Nothing has to be written back.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 16-pointer-slices 2
examples/borrow/try.sh reject 16-pointer-slices
```
