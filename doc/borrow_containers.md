# B7 — indexing borrowed windows

A parser can index many substrings or packet sections without copying
their contents. Import `std/windowtables` to associate keys with half-open
ranges in one borrowed source. The source must outlive the whole index.

```nim
import std/[assertions, windowtables]

proc indexPacket =
  var data = @[10, 20, 30, 40]
  block:
    var sections = initWindowTable[string, int](data)
    doAssert sections.put("body", 1, 4)
    block:
      let part = sections.getWindow("body")
      doAssert part[0] == 20
    doAssert sections.put("body", 2, 4)
    doAssert not sections.put("body", -1, 4)
    doAssert sections.getWindow("body").len == 2
    sections.del "body"
    doAssert "body" notin sections
  data.add 50

indexPacket()
```

## Which value carries the borrow?

`WindowTable[K,T]` stores a single `openArray[T]` and a private
`Table[K, Bounds]`. Each entry stores its key and two integer positions.
The ordinary table manages the keys and positions, including rehashes.
Element data remains in the original buffer. Keys follow the usual
`Keyable` rules. The tests cover owned string keys and integer keys.
This module does not add support for keys that themselves carry views.

| Operation | Result | Borrow retained |
|---|---|---|
| Initialize from an array or sequence | Empty index | Source until the index leaves scope |
| Insert or replace with [first, past) | True if 0 <= first <= past <= len, false with no index change otherwise | Same source |
| Remove a key | Missing key is ignored | Same source, even after the last removal |
| Look up a key | Read-only window, missing key terminates via doAssert | The index until the returned view leaves scope |
| Iterate | Key and corresponding view | Index throughout iteration |

The compiler rejects resizing the source while the index lives, deleting
or replacing entries while a lookup is borrowed, and adding or deleting
entries during iteration. Use a block to end a lookup before changing the
index. Independent buffers can still grow.

## Scope of the experiment

On the B0 development baseline, the following direct use of
`Table[int, openArray[int]]` is rejected at insertion and deletion.
The diagnostics concern a parameter borrow leaving the procedure in the
table implementation. This is a baseline observation, not an expected
permanent restriction.

```nim
import std/tables

proc standard =
  var data = @[1, 2]
  var t = initTable[int, openArray[int]]()
  t[1] = data.toOpenArray()
  t.del 1

standard()
```

The specialized representation keeps mutable indexing separate from the
lifetime of a single immutable source. A key can be rebound to another
range of that source. Different owners per entry, mutable values, and
precisely ending per-key borrows on deletion would need a different
contract. No compiler rule or existing table implementation was relaxed.

Run `bin/hastur --no-build test tests/nimony/borrows`. The four
`twindowtable*` tests cover scope, replacement, missing keys, empty
windows, rejected intervals, ordinary and indexed table paths, and six
rejected mutations. The no-copy case forbids element duplication via both
`=copy` and `=dup`.
