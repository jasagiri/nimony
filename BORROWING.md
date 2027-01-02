# Borrow checking for views: what there is to try

Branches on top of Nimony that let you store, return and split views (`openArray`, `lent`) and have the compiler check them. Each feature is a branch of its own, so you can take one and leave the rest. Nothing here is a pull request; I send those one at a time, starting with the small fixes.

[`borrowing/common`](https://github.com/jasagiri/nimony/tree/borrowing/common) is the part that all features need. Each other branch is `common` plus one feature, and the links show only that difference.

## Try it

```
git fetch https://github.com/jasagiri/nimony borrowing/sources
git checkout FETCH_HEAD
nim c -r src/hastur/hastur build all
bin/nimony c -r examples/borrow/05-sources/step1.nim
```

Each example has two steps: one that compiles, and one change to it.

## The common part

Views can be stored in objects, tuples and containers, captured, returned and yielded, and the checker follows them. `{.feature: "lastViewRead".}` ends a borrow at the last read instead of the end of the scope; it is off by default. [Examples 01 to 04](https://github.com/jasagiri/nimony/tree/borrowing/common/examples/borrow), documentation in `doc/view_borrows.md` and `doc/borrow_last_read.md`. +12,530 lines, most of them tests, examples and documentation.

## The features

| Branch | What you can write with it | Example | Documentation | Lines |
|---|---|---|---|---|
| [`borrowing/sources`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/sources) | Say which argument a result borrows from: `{.borrowFrom(b).}` | [05-sources](https://github.com/jasagiri/nimony/tree/borrowing/sources/examples/borrow/05-sources) | `doc/borrow_sources.md` | +984 |
| [`borrowing/scalar`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/scalar) | Keep a read-only reference to one element in an object | [06-scalar](https://github.com/jasagiri/nimony/tree/borrowing/scalar/examples/borrow/06-scalar) | `doc/borrow_scalar.md` | +370 |
| [`borrowing/fields`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/fields) | `lent T` and `var T` as the type of a field | [07-fields](https://github.com/jasagiri/nimony/tree/borrowing/fields/examples/borrow/07-fields) | `doc/borrow_fields.md` | +652 |
| [`borrowing/regions`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/regions) | Write to several parts of one array, checked at run time not to overlap | [08-regions](https://github.com/jasagiri/nimony/tree/borrowing/regions/examples/borrow/08-regions) | `doc/borrow_regions.md` | +339 |
| [`borrowing/slices`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/slices) | The same, proven at compile time from the bounds | [09-slices](https://github.com/jasagiri/nimony/tree/borrowing/slices/examples/borrow/09-slices) | `doc/borrow_slice_snapshots.md` | +1171 |
| [`borrowing/tables`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/tables) | Views as the values of a table; an index over one buffer without copies | [10-tables](https://github.com/jasagiri/nimony/tree/borrowing/tables/examples/borrow/10-tables) | `doc/borrow_containers.md` | +545 |
| [`borrowing/heap`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/heap) | Follow a view that is behind a `ref` through its aliases | [11-heap](https://github.com/jasagiri/nimony/tree/borrowing/heap/examples/borrow/11-heap) | `doc/borrow_ref_paths.md` | +595 |
| [`borrowing/forwarding`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/forwarding) | Pass parts of one variable on as separate arguments | [12-forwarding](https://github.com/jasagiri/nimony/tree/borrowing/forwarding/examples/borrow/12-forwarding) |  | +164 |
| [`borrowing/tasks`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/tasks) | Hold a view across a suspension, and lend it to worker threads | [13-tasks](https://github.com/jasagiri/nimony/tree/borrowing/tasks/examples/borrow/13-tasks) | `doc/borrow_suspend.md` | +1399 |
| [`borrowing/pointers`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/pointers) | Follow `addr` and copies of a pointer inside a routine | [14-pointers](https://github.com/jasagiri/nimony/tree/borrowing/pointers/examples/borrow/14-pointers) | `doc/borrow_pointers.md` | +1303 |
| [`borrowing/facts`](https://github.com/jasagiri/nimony/compare/borrowing/common...borrowing/facts) | A hook for tools that want to read what the checker found. No change to what compiles |  |  | +39 |

Where to start: **sources**. It is opt-in for each declaration and adds no grammar.

## Fixes that stand on their own

These are bugs in Nimony today, with or without the features. They are in `common` and I send each as its own pull request.

| Fix | Report or pull request |
|---|---|
| A closure that is called through an index | #3818 |
| A proc type is declared after the types of its parameters | #3814; more commits on it will make nifasm read a type in one place |
| A value in a constructor changes while the constructor is evaluated | https://github.com/planetis-m/nimony-bugs-llms/issues/1525 |
| A call that writes behind a `ref` while a view of it is alive | no report yet |
| `noSideEffect` is not enforced for a proc that is passed as a callback | https://github.com/planetis-m/nimony-bugs-llms/issues/911 |
| An indexed view argument of an inline iterator | no report yet |

## Known gaps

- A borrow of a part of a call's result (`f(x).field`) is not followed.
- `(s, s[0]) = (@[4, 5, 6], 7)` still writes into the old `s` (https://github.com/planetis-m/nimony-bugs-llms/issues/1586).
- A pointer loses its source when it goes through an integer or a foreign proc.
- `slices` touches the same lines as six other features, so merging it with one of them needs a small resolution by hand.
- "No error" means that no rule was violated that the checker knows. It is not a proof that the program is free of dangling views.

## Tests

All on Linux (x86-64), on 2 January 2027:

- `borrowing/common`: `hastur all` (2008 tests), `hastur native` (1320) and `hastur boot` pass.
- Each feature alone: `hastur build all` and the tests in `tests/nimony/borrows`, `tests/nimony/macros` and `tests/nimony/stdlib` pass.
- All features together: `hastur all` (2095), `hastur native` (1353) and `hastur boot` pass.

The features were not run alone on `hastur native`, and nothing was run on Windows. On macOS (arm64) only the examples of `borrowing/sources` were run.
