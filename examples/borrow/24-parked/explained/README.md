# A call is waiting. Is what it reads still lent?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/24-parked)

**Yes. The view waits together with the call, in the same frame as the list.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc evening() =
  let order = Order()
  drive(delay serve(order, @[10, 20]))
  echo "kitchen"
  drive(order.resume)
```

Both steps print the same:

<!-- source: recorded.txt -->
```
serve 10
kitchen
serve 20
dishes 3
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc serve(order: Order; dishes: sink seq[int]) {.passive.} =
  var items = dishes
  block:
    let view = items.toOpenArray()
    echo "serve ", view[0]
    order.resume = delay()
    suspend()
    when defined(borrowConflict):
      items.add 30  # rejected
    echo "serve ", view[1]
  items.add 30
  echo "dishes ", items.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/24-parked/step2.nim(25, 7) Error: 'items' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

A passive proc keeps its variables in a frame that survives the wait, `items` as well as `view`. A wait is just a line between two reads for the checker. The list was handed over with `sink`, so nobody outside can change it.

## Where it ends

- A view of the caller's list cannot be given to a delayed call: the caller may be gone when it goes on.
- Everything here runs on one thread. For threads see 13.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. Why is `kitchen` printed between the two dishes?
<details><summary>Answer</summary><code>suspend</code> returns to <code>evening</code>, which goes on until it resumes the order.</details>

2. Would `items.add 30` before the first line be accepted?
<details><summary>Answer</summary>Yes, there is no view yet.</details>

3. What does step 1 pay for its freedom?
<details><summary>Answer</summary>A copy of all dishes, for one read after the wait.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 24-parked 2
examples/borrow/try.sh reject 24-parked
```
