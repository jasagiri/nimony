# A pointer is moved to another list. Does the view of the first one still hold?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/14-pointers)

**It does, and it stays checked. The loan belongs to the list, not to the pointer.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  var receipt: seq[int] = @[]
  for price in active[]: receipt.add price
  active = addr next
  active[].add 12
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]
```

Both steps print the same:

<!-- source: recorded.txt -->
```
invoice 45
next order 12
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc checkout() =
  var first = @[30, 15]
  var next: seq[int] = @[]
  var active = addr first
  let printer = active
  let receipt = printer[].toOpenArray()
  active = addr next
  active[].add 12
  when defined(borrowConflict):
    let adjustment = printer
    adjustment[].add 7  # rejected
  echo "invoice ", receipt[0] + receipt[1]
  echo "next order ", next[0]
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/14-pointers/step2.nim(22, 5) Error: 'first' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The checker keeps track of what each pointer can lead to. `printer` and `adjustment` lead to `first`, which the receipt reads. `active` led there too, but was moved. Changing `next` through it is harmless.

## Where it ends

- Only pointers made with `addr` from local variables are followed. One that comes from outside is not.
- A cast hides where a pointer leads.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What if `active[].add 12` came before `active = addr next`?
<details><summary>Answer</summary>It would change <code>first</code> and be refused.</details>

2. Does the receipt need `printer` after the first line?
<details><summary>Answer</summary>No. The view has the address of the prices itself.</details>

3. Is a pointer itself a loan?
<details><summary>Answer</summary>No. Only a view or a borrowed location made from it is.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 14-pointers 2
examples/borrow/try.sh reject 14-pointers
```
