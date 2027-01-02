# Borrows of stored and returned views

What the borrow checker does with a view that is stored in another value, captured or
returned. The rules it starts from are in [language.md](language.md), "Borrows carried by
views".

## Returning a view of the first parameter

A local `let` can hold an array view derived from the first parameter.
The underlying element still belongs to the caller. The following
routines use a slice of a nonempty array to return a field of that
element.

  ```nim
  type Item = object
    value: int

  func valueAtStart(a: openArray[Item]): lent int =
    let part = toOpenArray(a, 0, 0)
    part[0].value

  proc mvalueAtStart(a: var array[2, Item]): var int =
    let part = toMutOpenArray(a, 0, 0)
    part[0].value

  var items = [Item(value: 1), Item(value: 2)]
  mvalueAtStart(items) = 7
  assert valueAtStart(items) == 7
  ```

A `lent` result permits reading the field. A `var` result also permits
writing through it and needs a writable view. Making a local copy of
the array before slicing it would leave the result pointing into a
local variable and is rejected.

A tuple can contain both `lent` and `var` fields. Each field keeps its
own access mode. Saving the tuple keeps its borrow alive. For instance,
if a field refers to an element of a sequence, the caller cannot resize
that sequence while the tuple retains the borrow.

An object, tuple or array that holds a view can also own storage, such as
an array field. When a routine returns a view, `var T` or `lent T`, an
ordinary value parameter of such a type in first position is passed by
reference even if it is small. A view of its storage must refer to the
caller's copy.

A view received as a parameter, including one stored inside an object,
also follows the first parameter rule when returned. A routine cannot
save such a borrow in a global or another parameter's view field. Return
the view and let the caller store it. A `sink` parameter owns the value
it receives, so a view of its own storage cannot be returned.

## Replacing a stored view

Assigning a view to a field or a fixed array element replaces that part's
borrow. A copy stored elsewhere keeps its own borrow. The `Reader` of
"Borrows carried by views" in [language.md](language.md) can switch from one
sequence to another.

  ```nim
  proc replace =
    var a = @[1]
    var b = @[2]
    var r = reader(a)
    r.data = toOpenArray(b)
    a.add 3         # OK: r.data now borrows b
    echo r.data[0]  # 2
    b.add 4         # Error: b is borrowed
  ```

Slicing a view again keeps borrowing its underlying storage. When a
branch can leave either of two views in a field, both sources remain
protected. The same applies to an unknown array index. A call can copy
a view between fields of a `var` argument, or of the object that a `ref`
argument leads to. In that case overwriting just the original field may
leave another copy alive. A call that is known to only read the object
does not have this effect. When the compiler
cannot tell which fields carry a borrow, it can require the whole value
to be replaced before releasing it.

Passing a borrowed location to a `sink` parameter is an error when the
callee may take ownership of its storage. This includes a call in a
later argument that could consume the storage
before the view is read. An ordinary assignment or constructor can
still copy a value. The owner must keep its storage until the borrow
ends, even when no later expression names the owner directly.

## Views behind a `ref`

Copying a `ref` keeps the object alive, but not the storage its views
refer to. A `ref` to an object that holds a view therefore borrows like
the view, and so does a sequence, tuple, array or object that holds such
a `ref`. A store through one copy of the `ref` is seen through every
other copy.

  ```nim
  type
    Source = ref object
      data: openArray[int]
    Job = object
      source: Source

  proc run =
    var a = @[1]
    var job = Job(source: Source(data: []))
    block:
      let s = job.source
      s.data = toOpenArray(a)
    a.add 2                    # Error: a is borrowed by job
    echo job.source.data.len
  ```

The compiler does not record which of the objects inside `job` was
changed. Such a borrow lasts until `job` as a whole is replaced or goes
out of scope.

The type of a value decides whether it is checked for borrows. A `ref`
whose object borrows can therefore not be converted to a base type that
has no view. As an argument it can, if the routine is known to only read
the object.

## Sequences of views and closures

A sequence owns its buffer. A view stored in that buffer still borrows
its underlying data. Copying the sequence, storing it in another object
or taking one of its elements can keep that borrow alive.

  ```nim
  proc sumWindows(): int =
    var data = @[3, 5, 7]
    block:
      let windows = @[data.toOpenArray(0, 1), data.toOpenArray(1, 2)]
      proc total(): int {.closure.} =
        result = 0
        for w in windows:
          for i in 0 ..< w.len:
            result += w[i]
      result = total()
    data.add 11

  discard sumWindows()
  ```

The two windows share the middle element. The local call to `total`
can read both windows, and the enclosing block ends their borrows
before `data.add`. Returning `total` would allow a later call to read
a view of storage that has gone out of scope.

A closure that changes an owner also matters at the point of invocation.
For example, calling a local procedure that appends to `data` while
`windows` is live conflicts with the borrow. When a closure calls a
mutable callback field, the field can be replaced between the closure's
declaration and its invocation.

Copying a callback out of a sequence saves the value at that point.
An assignment through a mutable view changes the callback stored in the
sequence. Calling a saved copy can therefore have different effects
from calling the current element.

  ```nim
  type Task = proc() {.closure.}

  proc idle() = discard

  proc runTasks() =
    var data = @[1]
    proc append() {.closure.} = data.add 2
    let nop: Task = idle
    var tasks = @[nop, append]
    let saved = tasks[0]
    block:
      let update = toMutOpenArray(tasks)
      update[0] = append
    block:
      let view = toOpenArray(data)
      saved()
      # tasks[0]() would append to data while view borrows it.
      assert view.len == 1
    tasks[0]()
    assert data.len == 2

  runTasks()
  ```

When an index is unknown, the checker considers the callbacks that
could be selected. For a slice with known bounds it can exclude
elements outside the slice.

An iterator value can keep its arguments after a loop finishes. It
cannot take an argument that carries views. A loop that calls the
iterator directly can still borrow those arguments.

## Yielding a view

A `yield` of a view or a value holding one follows the same lifetime and
first parameter rules as a return. An iterator can read any of its view
arguments again when it resumes, even when it yields an integer. Their
storage stays borrowed for the duration of the loop. A view saved from
the loop keeps borrowing the storage it came from after the loop ends.
