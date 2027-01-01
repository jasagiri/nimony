# A tool is improved by the one who uses it, in the middle of the work. This one
# meets a question it cannot answer, edits its own source, reloads itself and asks
# again. Its list of answers is still there, nobody started anything a second time.
# Start it with:  nifexec run --build:"..." MOD.asm.nif -- path/to/nifexec prog.nim
{.feature: "assumeSync".}   # only one thread uses the globals
import std / [syncio, os, osproc, streams, cmdline, strutils, livereload]

var answers: seq[string] = @[]

proc solve(a: int; op: char; b: int): string =
  case op
  of '+': $(a + b)
  # more operators go here
  else: ""

proc learn(op: string): bool =
  ## Stands for a person or a model that writes the missing line.
  result = false
  try:
    let place = "  # more operators " & "go here\n"
    let source = readFile(paramStr(2))
    writeFile paramStr(2), source.replace(place, "  of '" & op & "': $(a " & op & " b)\n" & place)
    let p = startProcess(paramStr(1), args = ["reload", paramStr(0).changeFileExt("asm.nif")],
                         options = {poUsePath, poStdErrToStdOut})
    # The code changes in this loop, while the program waits for its own reload.
    while p.running:
      maybeHotCodeReload()
      sleep 1
    echo p.outputStream.readLine
    result = p.peekExitCode == 0
    p.close
  except: echo "cannot reload"

proc ask(a: int; op: char; b: int) =
  var answer = solve(a, op, b)
  if answer.len == 0:
    echo a, " ", op, " ", b, ": I cannot do that yet"
    if learn($op): answer = solve(a, op, b)
  answers.add answer
  echo a, " ", op, " ", b, " = ", answer, " (answer ", answers.len, ")"

proc main() =
  ask 2, '+', 3
  ask 6, '*', 7
  ask 9, '-', 4
  ask 5, '*', 5
  while true:
    echo "answers: ", answers.join(" ")
    flushFile stdout
    sleep 20

main()
