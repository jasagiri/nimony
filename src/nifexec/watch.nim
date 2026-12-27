#
#           nifexec — the "execute" step of the native backend
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this distribution.
#

## `nifexec run --watch`: which files the program is made of, and whether one of them was
## saved. `nimony` has written down both kinds: `MAIN.build.nif` names the modules and what
## they include, and the `.s.deps.nif` of each module what it read otherwise, with `slurp` or
## in a plugin. A path in them is relative to the directory the build ran in.
##
## A file is told from its older self by its time, its size and its identity, as many
## editors write a new file and rename it. It counts as saved once two looks in a row see
## the same: a build in the middle of a save would read half of it.

import std / [tables, os, times, algorithm, strutils]
import ".." / lib / [nifcore, nifcoreparse]

type
  Look = Table[string, string]   ## a file -> what tells it from an older or a newer one
  Watch* = object
    record: string               ## `MAIN.build.nif`
    files*: seq[string]
    failed: bool                 ## the last build
    began: Time                  ## of the last build
    built, seen: Look

const Saved = "saved"            ## no `identity` is like this

proc identity(file: string; since = high(Time)): string =
  ## "" if there is no such file; it can go away at any time. `Saved` if it is from `since`
  ## or later.
  try:
    let info = getFileInfo(file)
    if info.lastWriteTime >= since: return Saved
    result = $info.id & " " & $info.size & " " & $info.lastWriteTime.toUnix & " " & $info.lastWriteTime.nanosecond
  except OSError: result = ""

proc filesIn(dir: string): string =
  ## Without those an editor has for itself.
  var names: seq[string] = @[]
  for kind, f in walkDir(dir, relative = true):
    if kind in {pcFile, pcLinkToFile} and f[0] notin {'.', '#'} and f[^1] != '~': names.add f
  sort names
  result = names.join("/")

proc look(files: seq[string]; dirs: bool; since = high(Time)): Look =
  ## `dirs`: also at what else there is next to the files.
  result = initTable[string, string]()
  for f in files:
    result[f] = identity(f, since)
    let dir = f.parentDir & "/"
    if dirs and dir notin result:
      result[dir] = filesIn(if dir == "/": "." else: dir)

proc collect(n: var Cursor; node, key, ending: string; inside: bool; found: var seq[string]) =
  if n.kind != TagLit:
    skip n
    return
  let tag = n.tags.tagName(n.cursorTagId)
  if inside and tag == key:
    n.loopInto:
      if n.kind == StrLit and n.strVal.endsWith(ending): found.add n.strVal
      skip n
  elif not inside and tag == "do":
    n.into:
      let wanted = n.hasMore and n.kind == Ident and n.strVal == node
      while n.hasMore: collect(n, node, key, ending, wanted, found)
  else: skip n

proc strings(file, node, key: string; ending = ""): seq[string] =
  ## What each `(key "…")` in each `(do node …)` says; or, without a `node`, each
  ## `(key "…")` in the file itself.
  result = @[]
  var buf = parseFromFile(file)
  var n = beginRead(buf)
  if n.kind == TagLit:
    n.loopInto: collect(n, node, key, ending, node.len == 0, result)

proc sources(record: string): seq[string] =
  result = strings(record, "nifler", "input")
  for deps in strings(record, "nimsem", "output", ".s.deps.nif"):
    # A module that did not compile has none.
    if fileExists(deps):
      for f in strings(deps, "", "dependency"):
        if f notin result: result.add f

proc initWatch*(record: string): Watch =
  Watch(record: record, files: @[], failed: false, began: getTime(),
        built: initTable[string, string](), seen: initTable[string, string]())

proc begin*(w: var Watch) =
  ## A build is about to start. What is saved from now on may come too late for it.
  w.began = getTime()
  w.built = look(w.files, dirs = true)

proc finish*(w: var Watch; failed: bool) =
  ## The build is over, and may have written another record.
  w.failed = failed
  let before = if failed: w.files else: @[]
  if fileExists(w.record): w.files = sources(w.record)
  # One that failed did not get to all of the files.
  for f in before:
    if f notin w.files: w.files.add f
  for f, what in look(w.files, dirs = true, since = w.began):
    if f notin w.built: w.built[f] = what

proc isRecorded*(w: Watch): bool =
  ## Whether the last build was one of this program, and said what it read.
  w.files.len > 0 and identity(w.record, w.began) == Saved

proc saved*(w: var Watch): bool =
  ## To be called again and again.
  # What a failed build lacks may be a file that is not there yet.
  let now = look(w.files, dirs = w.failed)
  result = false
  if now == w.seen:
    for f, what in now:
      if what != w.built.getOrDefault(f): result = true
  w.seen = now
