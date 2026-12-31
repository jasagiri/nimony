# Can a field be a way to change someone else's variable?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/07-fields)

**Yes. A field of type `var int` writes to the original, and one of type `lent int` reads it.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Work on a copy

Step 1 works on a copy of the number and has to write it back.

<!-- source: ../step1.nim -->
```nim
proc sell() =
  var available = 12
  block:
    var counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
    available = counter.seats
  echo "after next sale ", available
```

Both steps print the same:

<!-- source: recorded.txt -->
```
sold 3, seats left 9
after next sale 8
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc sell() =
  var available = 12
  block:
    let counter = Counter(seats: available)
    counter.seats -= 3
    block:
      let receipt = Receipt(sold: 3, remaining: counter.seats)
      when defined(borrowConflict):
        dec counter.seats  # rejected
      echo "sold ", receipt.sold, ", seats left ", receipt.remaining
    dec counter.seats
  echo "after next sale ", available
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/07-fields/step2.nim(26, 20) Error: 'counter' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

There is one seat count and no copy to write back. A `var` field is an exclusive loan: while `counter` lives, `available` cannot be touched directly. From it you can lend a reading field, and until that ends `counter` may not write either.

## Where it ends

- It must be turned on with `{.feature: "borrowedFields".}`.
- An object with such a field cannot be stored where it outlives the variable.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What does `echo available` print right after the block?
<details><summary>Answer</summary>8: three seats and then one were sold out of 12.</details>

2. Why does `counter` work although it is a `let`?
<details><summary>Answer</summary>What is fixed is where <code>seats</code> leads. The number there may change.</details>

3. What could go wrong in step 1 that cannot here?
<details><summary>Answer</summary>Forgetting <code>available = counter.seats</code>.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 07-fields 2
examples/borrow/try.sh reject 07-fields
```
