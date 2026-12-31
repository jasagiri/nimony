#
#           nifasm — the NIF assembler
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this distribution.
#

## What the loops of a proc do with views: with an `openArray` and with everything that has
## one in it. A view points into memory that something else owns. The compiler proves that
## the owner leaves it alone, for each version of a proc by itself. When a loop goes on in
## the new version (see `LiveLoop`), the view it brings along was the old version's. So the
## new one can only rely on it if the old loop still used it, and always for the same memory.
##
## A variable is told by its number among the views declared before: the code before the
## loops is the same in both versions. Everything that is not known to be a read counts as
## a change, as does all that is done by way of a pointer.

import std / [tables, strutils]
import "../../lib" / nifcore
import livestate

include compat2   # getOrQuit

const
  Operands = ["cast", "mem", "dot", "at", "arg", "res", "rel"]
    ## parts of an instruction
  Loads = ["mov", "movsx", "movzx", "movap", "movs", "movd", "movq", "gload"]
    ## read all but the first operand
  Compares = ["cmp", "test"]

type
  LoopViews* = object
    used*: seq[int]           ## those from before it that it or the code behind it mentions
    moved*: seq[int]          ## of these the ones it can have changed
  Walk = object
    known: OrderedTable[string, bool]
    views: OrderedTable[string, (int, bool)]
                              ## the number of a variable, and whether it is a pointer to one
    before: seq[int]          ## for each loop: how many there were
    loops: seq[LoopViews]

proc isView(n: Cursor; known: OrderedTable[string, bool]): bool =
  case n.kind
  of Symbol: result = known.hasKey(liveName(symName(n)))
  of TagLit:
    result = false
    var k = n
    k.into:
      while k.hasMore:
        if isView(k, known): result = true
        skip k
  else: result = false

proc mention(w: var Walk; name: string; writes: bool) =
  if not w.views.hasKey(name): return
  let (number, isPtr) = w.views.getOrQuit(name)
  for i in 0 ..< w.loops.len:
    if number < w.before[i]:
      if number notin w.loops[i].used: w.loops[i].used.add number
      if (writes or isPtr) and number notin w.loops[i].moved: w.loops[i].moved.add number

proc walk(w: var Walk; n: Cursor; writes: bool) =
  case n.kind
  of Symbol: mention w, symName(n), writes
  of TagLit:
    let tag = n.tags.tagName(n.cursorTagId)
    if tag == "kill": return
    if tag == "var" or tag == "param":
      var d = n.childCursor
      let name = symName(d)
      skip d                                    # name
      skip d                                    # where it is
      if d.hasMore and isView(d, w.known):
        w.views[name] = (w.views.len, d.kind == TagLit and d.tags.tagName(d.cursorTagId) in ["ptr", "aptr"])
      return
    if tag == "loop":
      w.before.add w.views.len
      w.loops.add LoopViews()
    var k = n
    var first = true
    k.into:
      while k.hasMore:
        let changes =
          if tag in Operands: writes
          elif tag in Loads: first
          else: tag notin Compares
        walk w, k, changes
        first = false
        skip k
  else: discard

proc loopViews*(decl: Cursor; known: OrderedTable[string, bool]): seq[LoopViews] =
  ## Of all loops of a proc in the order of the text. `known` are the types of views.
  var w = Walk(known: known)
  walk w, decl, false
  result = w.loops

proc keepsViews*(was, now: LiveLoop): bool =
  ## Whether the new version can go on with the views the old one has at the start of the loop.
  result = true
  for v in now.views:
    if v notin was.views or v in was.moved: result = false

proc addViewTypes*(parts: OrderedTable[string, seq[string]]; res: var OrderedTable[string, bool]) =
  ## `parts`: a type -> the types in it; "" is a borrowed location.
  for name in parts.keys:
    if name.substr(0, name.find('.') - 1) in ["openArray", "MutOpenArray"]: res[name] = true
  var more = true
  while more:
    more = false
    for name, inside in parts:
      if not res.hasKey(name):
        for t in inside:
          if t.len == 0 or res.hasKey(t):
            res[name] = true
            more = true
            break

proc collectParts(n: Cursor; res: var seq[string]) =
  case n.kind
  of Symbol: res.add liveName(symName(n))
  of TagLit:
    let tag = n.tags.tagName(n.cursorTagId)
    if tag in ["lent", "mut"]: res.add ""
    # What a proc takes or returns is not in it.
    if tag in ["proctype", "itertype"]: return
    var k = n
    k.into:
      while k.hasMore:
        collectParts k, res
        skip k
  else: discard

proc addParts*(name: string; typ: Cursor; res: var OrderedTable[string, seq[string]]) =
  ## Of a type in Leng. What a `ref` points to is a type that hexer made, so sem's do not lead there.
  collectParts typ, res.mgetOrPut(name, @[])

proc collectTypeParts*(n: Cursor; res: var OrderedTable[string, seq[string]]) =
  ## Of all types that are declared in `n`, which is what sem wrote.
  if n.kind != TagLit: return
  if n.isNode("type"):
    var parts: seq[string] = @[]
    var name = ""
    var k = n
    k.into:
      name = liveName(symName(k))
      skip k
      while k.hasMore:
        if k.isNode("pragmas"):
          var p = k
          p.into:
            while p.hasMore:
              if p.isNode("view"): parts.add ""
              skip p
        else: collectParts k, parts
        skip k
    for p in parts: res.mgetOrPut(name, @[]).add p
  else:
    var k = n
    k.into:
      while k.hasMore:
        collectTypeParts k, res
        skip k
