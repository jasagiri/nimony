## Save the recipient before writing the label
## The formatter overwrites its destination before reading the name. A copy
## keeps the name intact even if the destination happens to be that field.
##
## 宛名を整形する関数は名前を読む前に出力欄を上書きする。
## 名前を先に複製しておけば、出力欄と名前の欄が重なっても元の名前を読める。

import std/syncio

proc writeLabel(dest: var string; name: string) =
  dest = "To "
  dest.add name

proc ship() =
  var fields = @["draft", "Mina"]
  let savedName = fields[1]
  writeLabel(fields[0], savedName)
  echo fields[0]

ship()
