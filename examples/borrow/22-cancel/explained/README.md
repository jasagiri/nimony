# You cancelled the search. Is the album yours again?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/22-cancel)

**Not yet. The search stops, but the album is lent until the handle of the job is gone.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  var copy: seq[int] = @[]
  for focus in album: copy.add focus
  var job = submitOwned(move(copy), pool, 0, sharp, 2)
  discard job.waitBorrowed()
  doAssert job.cancelBorrowed()
  album.add 55
  let found = job.finishBorrowed()
  echo "looked at ", found.processed, ", sharp ", found.value
  echo "album ", album.len
  pool.shutdown()
```

Both steps print the same:

<!-- source: recorded.txt -->
```
looked at 2, sharp 1
album 7
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc search() {.raises.} =
  let pool = newBorrowPool(1)
  var album = @[80, 20, 90, 60, 10, 70]
  block:
    var job = submitBorrowed(album.toOpenArray(), pool, 0, sharp, 2)
    discard job.waitBorrowed()
    doAssert job.cancelBorrowed()
    when defined(borrowConflict):
      album.add 55  # rejected
    let found = job.finishBorrowed()
    echo "looked at ", found.processed, ", sharp ", found.value
  album.add 55
  echo "album ", album.len
  pool.shutdown()
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/22-cancel/step2.nim(23, 7) Error: 'album' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

Whether `cancelBorrowed` came in time is only known when the program runs: a worker may be in the middle of a chunk. The end of the handle is a place in the source, and there it waits until no worker reads. That is what the check can rely on.

## Where it ends

- Cancelling takes effect between two chunks. A long chunk is finished first.
- `cancelBorrowed` returns `false` if the job was already complete.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What does `looked at 2` tell?
<details><summary>Answer</summary>The number of photos that were read before the job was cancelled.</details>

2. Is the result thrown away by cancelling?
<details><summary>Answer</summary>No. <code>finishBorrowed</code> gives the last checkpoint.</details>

3. How could the album be free right after cancelling?
<details><summary>Answer</summary>End the block there, so that the handle goes away.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 22-cancel 2
examples/borrow/try.sh reject 22-cancel
```
