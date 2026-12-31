# How do you give away a part and get the whole back?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/21-split)

**Split a region. While the halves live the whole is locked, and it returns when they are gone.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Divide by index

Step 1 copies nothing, but each call can reach the whole deck.

<!-- source: ../step1.nim -->
```nim
proc deal(cut: int) =
  var deck = @[0, 0, 0, 0, 0]
  number(deck, 0, cut, 10)
  number(deck, cut, deck.len, 20)
  deck[0] = 99
  deck.add 7
  echo "cut ", cut, ": ", deck[0], " ", deck[1], " ", deck[2], " ", deck[3], " ", deck[4]
  echo "cards ", deck.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
cut 2: 99 11 20 21 22
cards 6
cut 3: 99 11 12 20 21
cards 6
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc deal(cut: int) =
  var deck = @[0, 0, 0, 0, 0]
  block:
    var table = deck.borrowMut()
    block:
      var halves = table.splitAtMut(cut)
      number(halves.left, 10)
      when defined(borrowConflict):
        table[0] = 99  # rejected
      number(halves.right, 20)
    table[0] = 99
  deck.add 7
  echo "cut ", cut, ": ", deck[0], " ", deck[1], " ", deck[2], " ", deck[3], " ", deck[4]
  echo "cards ", deck.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/21-split/step2.nim(21, 9) Error: 'table' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

Each loan is made from the one before: `deck` lends to `table`, `table` to `halves`. They end in the opposite order. `splitAtMut` checks the cut once, so the halves cannot meet, whatever number `cut` is.

## Where it ends

- A cut outside the deck stops the program. If you want an answer instead, use 08.
- A region cannot be copied, only lent on, for example with `reborrow(first, past)`.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Could the two calls of `number` run at the same time?
<details><summary>Answer</summary>Nothing they touch is shared, so yes in principle; for threads see 19.</details>

2. What is `halves.right[0]` for `cut` 3?
<details><summary>Answer</summary>Position 3 of the deck. A region counts from zero.</details>

3. Why are there two blocks?
<details><summary>Answer</summary>The inner one ends the halves, the outer one ends the table.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 21-split 2
examples/borrow/try.sh reject 21-split
```
