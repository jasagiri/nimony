# Experimental borrowed results with named sources

Import `std/borrowsources` at the declaration site. The pragma macro
checks the declaration and generates an expression template. This experiment
uses Nimony's existing type checking, ownership rules and calling convention.
It introduces no new grammar and does not change unannotated procedures.

```nim
import std/[borrowsources, syncio]

proc second*[T](a, b: var T): var T {.borrowFrom(b).} =
  result = b

proc choose*[T](left, right: openArray[T]; takeRight: bool): openArray[T] {.borrowFrom((left, right)).} =
  if takeRight: return right
  result = left

proc run() =
  var a = 1
  var b = 2
  second(a, b) = 42
  echo a, " ", b
  var left = @[10]
  var right = @[30]
  block:
    let v = choose(left.toOpenArray(), right.toOpenArray(), true)
    echo v[0]
  left.add 20
  right.add 40

run()
```

The program prints `1 42` and `30`. See
[the imported declarations](../tests/nimony/macros/deps/mborrowsources.nim)
and [the caller](../tests/nimony/macros/tborrow_sources.nim) for a
two-module example.

## One mutable location (B2)

The declaration takes exactly two `var` parameters. The result type must
match the source as written. Only a single statement `result = source`
is supported. The macro checks the named source against the formals, then
projects the selected variable at the use site. The public template retains
the declaration's parameter types, generic parameters and export marker.

A second macro checks the actual arguments at expansion time. Use distinct
variable names. Calls and indexed expressions are rejected because projection
could skip an argument's evaluation. The name check is syntactic and does
not prove disjointness of arbitrary aliases. The projected location is still
subject to the ordinary checks at its use. This form models a projection,
without the two simultaneous mutable borrows of a procedure call.

The prototype originally forwarded to a helper with the selected parameter
first. In a release build, assigning through a generic `var bool` result in
that version left the value unchanged. A separate forwarding template
without this macro exhibited the same behavior. The direct projection
avoids this lowering. Before extending the experiment to arbitrary bodies,
verify evaluation order and generic mutable results on each backend.

## Two read-only sources (B5)

Name the first two parameters in declaration order. Both and the result
must have the same literal `openArray[T]` type. One additional selector
parameter is allowed. A private procedure receives the two descriptors
as a named tuple in its first argument, followed by the optional selector.
The body sees both original parameter names. The public template constructs
the tuple directly at the call and passes each input once. This carries
both sources through the existing first-argument rule. It does not clone
elements. A returned view cannot come from the selector.

The caller must keep both sources available for the lifetime of the
returned view, regardless of which branch ran. A third, unrelated sequence
can still change. The compiler rejects writing either backing sequence
before the view is consumed. The existing scope rules apply.

## Limits and tests

Use a plain module-level `proc` with a body, named parameters without
defaults and no extra pragmas. Use `import std/borrowsources` so the
helper macro is in scope. Avoid the internal names `stableBorrowCall`,
`borrowSourcePair` and `borrowSourceImpl` followed by the procedure name.
Use direct calls. The generated template does not provide an addressable
procedure, an indirect-call contract or a foreign ABI. A diagnostic on an
expanded call may point to the declaration. Extending the ABI would also
require propagating source identities across indirect calls and checking
borrowed locations in the compiler and backends.

Run after building the tools from the repository root.

```sh
bin/hastur --no-build --jobs:2 --parallelBuild:1 test tests/nimony/macros
bin/nimony c -r tests/nimony/macros/tborrow_sources.nim
bin/nimony n -r -d:release tests/nimony/macros/tborrow_sources.nim
```

The negative tests separate declaration errors, return checks, argument
effects and mutation checks so each phase must report its own diagnostic.
