# How do you say which argument a result reads from?

> Written for: someone who can read Nim and knows `openArray`, but has not read about borrowing in Nimony (assumed, not asked). Left out: how the checker works inside. Time: 3 minutes.

[日本語](README.ja.md) · [Source](https://github.com/jasagiri/nimony/tree/borrow-examples/examples/borrow/05-sources)

**With `from (jazz, rock)` in the signature. What is not named stays free.**

## On one page

![The lines of step 2 from top to bottom, beside one lane per list that shows while it is lent](figures/loan.en.svg)

One lane per owner. Blue: lent for reading, nobody may change it. Orange: lent for writing, only the borrower may use it. White: free. A cross is a change that the compiler refuses, a tick one that it accepts.

## Step by step

### 1. Copy first

Step 1 works without any borrowing. The price is the copy.

<!-- source: ../step1.nim -->
```nim
proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let queue = playlist(requests, jazz, rock)
  requests.add 0
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len
```

Both steps print the same:

<!-- source: recorded.txt -->
```
playlist 41 42
requests 2
```

### 2. Borrow instead

What step 2 has instead:

<!-- source: ../step2.nim -->
```nim
proc queueTracks() =
  var requests = @[1]
  var jazz = @[41, 42]
  var rock = @[31, 32, 33]
  let pick: Picker = playlist
  let queue = pick(requests.toOpenArray(), jazz.toOpenArray(), rock.toOpenArray())
  requests.add 0
  when defined(borrowConflict):
    jazz.add 43  # rejected
  echo "playlist ", queue[0], " ", queue[1]
  echo "requests ", requests.len
```

### 3. Change it too early

With `-d:borrowConflict` the marked line is compiled, too. The compiler stops there:

<!-- source: recorded.txt -->
```
examples/borrow/05-sources/step2.nim(27, 5) Error: 'jazz' is borrowed and cannot be mutated [pass --verbose for the Final IR]
```

## Why this is safe

The caller only sees the signature, so the promise has to be there. The body is checked against it: returning a view of `requests` from `playlist` is refused. A proc type carries the promise too, so it also holds for a call through a variable.

## Where it ends

- The caller keeps both `jazz` and `rock` lent, as it cannot know which one was picked.
- A result of type `var T` can name one source only.

Two-digit numbers are other examples in [the list](../../README.md).

## Check yourself

1. What if `from (jazz)` were written, and `rock` returned?
<details><summary>Answer</summary>The body does not keep the promise, and the compiler refuses it.</details>

2. Can a proc without `from` be assigned to `Picker`?
<details><summary>Answer</summary>No. The two make different promises.</details>

3. Is the sources list there when the program runs?
<details><summary>Answer</summary>No. It is for the check only.</details>

## Run it

With Nim, a C compiler, git and curl:

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 05-sources 2
examples/borrow/try.sh reject 05-sources
```
