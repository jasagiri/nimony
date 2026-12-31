#
#           nifexec — the "execute" step of the native backend
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this distribution.
#

## The tests in `tests/live`, the second half of `hastur live`. Each has a directory of its
## own, so that branches that add some do not get in each other's way. In it are the versions
## of a program that does not end, and `session.txt`:
##
##   v2            start this version, or reload to it
##   v2 3          the reload ends with this exit code
##   > text        a line that the program prints from then on starts like this
##   only a|b      every line it prints starts with one of these
##   text          is in the answer of the last reload

import std / [os, osproc, strutils, syncio]

type
  Live = object
    dir, nif: string
    p: Process

var
  failures = 0
  testName = ""

proc check(cond: bool; msg: string) =
  if not cond:
    inc failures
    echo "FAILURE ", testName, ": ", msg

proc bin(tool: string): string = quoteShell(getAppDir() / tool)

proc output(x: Live): seq[string] =
  ## The complete lines so far.
  let s = if fileExists(x.dir / "out.txt"): readFile(x.dir / "out.txt") else: ""
  result = s.substr(0, s.rfind('\n')).splitLines
  if result.len > 0 and result[^1].len == 0: result.setLen result.len - 1

proc start(name, src: string): Live =
  let dir = getCurrentDir() / "nimcache" / "live" / name
  removeDir dir
  createDir dir
  result = Live(dir: dir)
  writeFile dir / "prog.nim", src
  let build = bin("nimony") & " n --opt:none --noLinking --nimcache:" & quoteShell(dir / "nimcache") & " " &
              quoteShell(dir / "prog.nim")
  let (o, code) = execCmdEx(build)
  if code != 0: quit "FAILURE " & name & ": cannot build:\n" & o
  for f in walkFiles(dir / "nimcache" / "n" / "*" / "*.asm.nif"):
    if f.extractFilename == f.parentDir.extractFilename & ".asm.nif": result.nif = f
  result.p = startProcess("/bin/sh", args = ["-c", "exec " & bin("nifexec") & " run --build:" & quoteShell(build) & " " &
    quoteShell(result.nif) & " >" & quoteShell(dir / "out.txt") & " 2>" & quoteShell(dir / "err.txt")])
  while result.output.len == 0 and result.p.peekExitCode == -1: sleep 5

proc awaitLine(x: Live; at: var int; want: string) =
  for _ in 0 ..< 2000:
    let now = x.output
    while at < now.len:
      inc at
      if now[at - 1].startsWith(want): return
    if x.p.peekExitCode != -1: break
    sleep 5
  let have = x.output
  check false, "no line that starts with: " & want & "\nthe last one: " & (if have.len > 0: have[^1] else: "")

proc run(dir: string) =
  testName = dir.extractFilename
  var x = Live()
  var answer = ""
  var only: seq[string] = @[]
  var at = 0                    # the first line of the output that was not looked at
  for line in lines(dir / "session.txt"):
    let words = line.splitWhitespace
    if words.len == 0: discard
    elif fileExists(dir / words[0] & ".nim"):
      let src = readFile(dir / words[0] & ".nim")
      let want = if words.len > 1: parseInt(words[1]) else: 0
      if x.p == nil: x = start(testName, src)
      else:
        writeFile x.dir / "prog.nim", src
        let (o, code) = execCmdEx(bin("nifexec") & " reload " & quoteShell(x.nif))
        answer = o
        check code == want, words[0] & ": exit code " & $code & "\n" & o
        # the line that is being printed can be older
        at = x.output.len + 1
    elif line.startsWith("> "): awaitLine x, at, line.substr(2)
    elif line.startsWith("only "): only = line.substr(5).split('|')
    else: check line in answer, "expected in the answer: " & line & "\ngot: " & answer
  check x.p.peekExitCode == -1, "the program ended by itself: " & readFile(x.dir / "err.txt")
  x.p.terminate
  discard x.p.waitForExit
  x.p.close
  if only.len > 0:
    for line in x.output:
      var known = false
      for o in only:
        if line.startsWith(o): known = true
      check known, "the program printed: " & line

var found = 0
for dir in walkDirs("tests" / "live" / "*"):
  if paramCount() == 0 or dir.extractFilename in commandLineParams():
    inc found
    run dir
if found == 0: quit "no such test in tests/live"
if failures > 0: quit $failures & " failures"
echo found, " live cases successful"
