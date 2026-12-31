# Borrowing without copying

[日本語](README.ja.md)

Each example is one small program in two steps. `step1.nim` works without borrowing, mostly with a copy. `step2.nim` borrows instead and prints the same. It also has one line that is marked `# rejected`: with `-d:borrowConflict` the compiler refuses it. In `explained/` there is one page about it, with a figure of what is lent from where to where.

This is an experiment in a fork. Nimony itself does not have these features yet.

## Start

```
git clone -b borrow-examples https://github.com/jasagiri/nimony
cd nimony
nim c -r src/hastur/hastur build all
examples/borrow/try.sh run 01-base 2
examples/borrow/try.sh reject 01-base
examples/borrow/try.sh check
```

`run` prints what step 2 prints, `reject` what the compiler says to the marked line, and `check` goes through all examples.

## The examples

The last column is the smallest branch that has the feature: `borrow/<name>`, and for 14 to 18 `borrow-build/<name>`. The branch `borrow-examples` has them all.

First what a loan is, and how it moves:

| Example | What it shows | Branch |
|---|---|---|
| [01-base](01-base/explained/README.md) | read two parts of a list in place | `base` |
| [02-views](02-views/explained/README.md) | an object keeps a view, a proc returns it | `views` |
| [03-core](03-core/explained/README.md) | only what was picked stays lent | `core` |
| [23-closure](23-closure/explained/README.md) | a callback captures a view | `views` |
| [24-parked](24-parked/explained/README.md) | a view waits together with the call | `views` |

Then what makes a loan shorter or more exact:

| Example | What it shows | Branch |
|---|---|---|
| [04-last-read](04-last-read/explained/README.md) | it ends at the last read | `last-read` |
| [05-sources](05-sources/explained/README.md) | a result names the arguments it reads | `sources` |
| [06-scalar](06-scalar/explained/README.md) | a view of one element that may be missing | `scalar` |
| [07-fields](07-fields/explained/README.md) | fields that read or change someone else's variable | `fields` |
| [12-forwarding](12-forwarding/explained/README.md) | write one element, read another in the same call | `forwarding` |

Parts of one list:

| Example | What it shows | Branch |
|---|---|---|
| [08-regions](08-regions/explained/README.md) | two parts whose bounds are checked while the program runs | `regions` |
| [21-split](21-split/explained/README.md) | split a part, and get the whole back | `regions` |
| [09-slices](09-slices/explained/README.md) | two parts whose bounds are proven while compiling | `slices` |
| [20-windows](20-windows/explained/README.md) | names for the parts of a list | `tables` |

Containers, objects and threads:

| Example | What it shows | Branch |
|---|---|---|
| [10-tables](10-tables/explained/README.md) | a table of views, freed one by one | `tables` |
| [11-heap](11-heap/explained/README.md) | two names for one object that has a view | `heap` |
| [13-tasks](13-tasks/explained/README.md) | a worker reads the list, and pauses | `tasks` |
| [22-cancel](22-cancel/explained/README.md) | what a cancelled task still holds | `tasks` |

By way of pointers, and all together:

| Example | What it shows | Branch |
|---|---|---|
| [14-pointers](14-pointers/explained/README.md) | the pointer moves on, the view stays | `pointers` |
| [15-pointer-last-read](15-pointer-last-read/explained/README.md) | 04 through a pointer | `with-pointers/last-read` |
| [16-pointer-slices](16-pointer-slices/explained/README.md) | 09 through a pointer | `with-pointers/slices` |
| [17-pointer-fields](17-pointer-fields/explained/README.md) | 07 through a pointer | `with-pointers/fields` |
| [18-pointer-tasks](18-pointer-tasks/explained/README.md) | 13 through a pointer | `with-pointers/tasks` |
| [19-dispatch](19-dispatch/explained/README.md) | a worker reads one half while you change the other | `all` |
