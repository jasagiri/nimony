# Replacing the code of a running program

`nifexec` is an optional last step of the native backend. It runs a program and,
on request, brings the running program up to date with its changed source: the
globals and the heap stay as they are, the code is replaced.

    nimony n --opt:none --noLinking prog.nim
    nifexec run --build:"nimony n --opt:none --noLinking prog.nim" nimcache/n/MOD/MOD.asm.nif
    nifexec reload nimcache/n/MOD/MOD.asm.nif      # from another terminal
    nifexec revert nimcache/n/MOD/MOD.asm.nif      # back to the version before

`reload` prints what happened and exits with 0 (applied), 3 (refused) or 1 (the
build failed). In the last two cases the program runs on, unchanged. It works on
Linux x86-64 and macOS arm64.

The machine that runs the program needs neither the source nor a compiler, only `nifexec`
and `nifasm`. Build elsewhere, for the same system, and copy the `.asm.nif`, `.c.nif` and
`.s.nif` files of `nimcache`. There, start the program without `--build`. For a new version
copy its files over the old ones, and then call `nifexec reload`.

`revert` brings the version before back, without its source and without a build. It is a reload
like any other, so the state stays and the same changes are refused, with one exception: a
global whose type got new fields loses them again. `revert` names them. What such a field
owns, such as the text of a string, is not freed. A second `revert` takes the first one back;
only one earlier version is kept. A reload that changes no code does not count as a version.

`nifexec run --watch --build:CMD` does a reload by itself whenever a source file is saved, and
prints what happened to its standard error. It runs CMD once before the program starts, too. What
it watches is what the build has read: the modules of the program, the files they include, and
those that `slurp` or a plugin reads; the standard library is not. CMD must therefore build this
program, in the directory `nifexec` is started in. A build that fails or a reload that is refused
is not tried again before the next file is saved. If a build fails because a file is missing, it is
enough to create that in a directory that has another file of the program. After a `revert` the
program stays at the version before until a file is saved. `reload` still works.

## How it works

The passes up to the `.asm.nif` files know nothing about this. `nifasm
--live-state` links an ordinary executable in which every proc starts with one
nop, and records where everything is. For a reload `nifasm --live-patch`
links the whole program again: at a new address, with the old globals in place.
`nifexec` stops the program with all its threads, copies the new code in and turns the nop at the start
of every old proc into a jump to the new version. Code pages are never writable
for the program itself.

On Linux `nifexec` traces the program and writes through `/proc/PID/mem`. On macOS
it holds the program's task port, which the program sends it while it starts, so
neither root nor a debugger entitlement is involved. There `nifexec` ends the program
when it is terminated itself, but cannot do so when it is killed with `SIGKILL`. It
also turns address randomization off for the program.

## Types with new fields

A global keeps its value when its object type, or the type of an object inside of it,
gets new fields or another order of fields. It gets a new place that starts with the
initial value the source gives it; then the fields it had are copied there by name.
A new field is therefore zeroed, even one of a type that has no nil, unless the
initial value is a constant. A field that is gone is refused, except by `revert`; one that has another type is refused, and
so is another type for the elements of an array.

This is only possible while nobody looks at the old place. `nifasm` records for every
proc after which instruction it no longer mentions which globals and types.
`nifexec` stops the program and looks for addresses of the old place in the
registers, the stacks, the globals and the heap, and for procs that are being
executed and go on to use it. If there are any it lets the program run on and tries
again, for up to two seconds; then the reload is refused and says what was in the
way. A `main` that keeps such a value in a local across its loop is always in the way.

Every word is taken for an address, so a number that looks like one can cause a
refusal without need. So can what a call that is over left on the stack, with one
exception: on Linux `nifasm` also records how large the frame of every proc is, and
return addresses count only where the calls in progress keep theirs. On macOS the
frames of the system libraries are in between, and all of them count. The search does not know about addresses the program hides, as
in the low bits of a word, at an address that is not a multiple of 8, or in a file.
The program is stopped while its memory is read, which takes longer the more it uses.

## What a reload does not do

- A type may only change while all its values are in globals, see above. If a `ref`,
  a `seq` or a pointer can lead to one, a changed type is refused: there may be
  values of it anywhere on the heap, and nothing can find and convert them.
  An alias is not a type: `type State = StateV1` may become `StateV2`, as long as
  no pointer changes its type with it.
- An enum may get new values, but the ones it had must keep their ordinals.
- A class keeps its methods and the classes it inherits from, as an object points to
  the method table its class had when it was made. A method may get another body, and
  there may be new classes; a new method, or an override where there was none, is refused.
- Module-level code does not run again. A new global starts at its constant initial
  value, or zeroed if it has none; `reload` says which. It also says when the source has
  another constant initial value for a global, or other module-level code, than what the
  program ran when it started. For a value
  that module-level code assigns to a global, the procs that compute it count, too.
- A range type may get other bounds. The values the program already has are not checked
  against them; `reload` says so.
- A proc from a `dynlib` that
  the program did not use before is bound when it is called for the first time. So is
  one whose library or whose name in it is another one now; the old library stays
  loaded, with the state it has. Neither is done for a `.varargs` proc: a new one must
  not be called, and one that is bound stays bound to what it was. A library that cannot
  be loaded, or has no such proc, is refused: `nifexec` tries it in a process of its own
  first, which runs the library's initialization code there once. A library whose file
  was replaced under the same name is not loaded again; `reload` says so. Put the version in the name.
  On Linux all this takes a program that is built with `-d:useLibc`; the default one is
  static and cannot load a library.
- A call in progress finishes in the code it was started in, unless it is in a loop: the
  next round of that can be in the new version, with the local variables as they are. This
  takes the same code before the loop and a frame of the same size, which has some room
  for new variables in the loop. `reload` names the procs where this is so as `soon in
  effect`, and the changed procs that go on with an old version as `NOT in effect yet`.
  So keep what comes before a loop that never returns small. `--noLinking` makes a proc with a
  loop save all registers at its start, or a change in the loop that needs one more would
  change the code before it. Files that an earlier build without it left in `nimcache` are not made
  again, so do the first build with `-f` then. A proc that was inlined
  changes together with the code it was inlined into; `--opt:none` prevents inlining.
- A call of a `.passive` proc that is suspended finishes in the version it was
  started in, with the frame of that version, so locals may come and go. That
  includes one that is queued in the thread pool or waits for the I/O ring. A type
  that such a call uses cannot change as long as its address is found in memory, and
  that can be long after it has finished, as memory that is out of use is searched,
  too. Give the changed type a new name instead: then the old calls keep the old type.
- There are 4 KB for new thread-local variables. On Linux an initial value other
  than zero is only seen by the main thread, as in any native program; on macOS a
  new one always starts zeroed, and `reload` says so if that matters.
- A proc that changed its signature is only called by new code.
- Procs with the same name in a module, and those without a name, are only numbered. The
  new version of one is found by what is in it, or by its signature. If one of them
  changes while another with the same signature comes or goes this is not enough, and the
  reload is refused; do it in two steps. When one is replaced by another they count as
  one that changed.
- Variables with the same name in a module, such as the `{.global.}` ones of two procs, are
  numbered, too. A reload that would give one the value of another is refused: put a new
  one behind the others, or give it a name of its own.
- Superseded code stays in memory until its place is needed, see below.

## The memory of superseded code

Closures, waiting calls and calls in progress may refer to code of any version, so all
versions stay at first. The program has 1 GB of address space for them on Linux and 640 MB on
macOS; `nifexec run --room:MB` sets a smaller limit. Once half of it is in use, a reload first
looks for the versions nothing leads to any more, and the next ones are put in their places:

- The program is stopped while `nifexec` searches its registers, its stacks, all memory it has
  written to and what the kernel keeps for it (the data of `epoll` and `kqueue`) for addresses of
  the code and the constants of each version. Again every word counts as an address, so this
  can keep a version without need. Addresses the C library hides are found, too: `nifexec`
  tries on itself how that is done.
- A version is also kept when an old proc of another one still ends up in it. That is
  where a proc went away or got another signature.
- The version the program was started with always stays: it is part of the executable.

`reload` says how many versions made place. One that a proc never leaves, or a constant of
which is still in use, such as the text a global was assigned, stays for good. If there
is no place left the reload is refused, and the program runs on.

Nothing is taken back while the program catches a signal or uses `io_uring`, as there is no way to
ask the kernel for the addresses it keeps for those. The same holds when its C library is not the
one `nifexec` uses, or hides addresses in a way `nifexec` does not know. An address that the program
itself hides, as described above for the globals, is not found; a program that does this to
addresses of procs or constants and takes that many reloads would crash.

Globals that no version uses any more keep their places. So do the addresses of external procs
and, on macOS, the constants with addresses in them: about 100 bytes for each version of a small
program. There are 256 MB for these.
