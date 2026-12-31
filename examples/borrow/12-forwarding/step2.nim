## Write the label while reading a different field
## Distinct indices let the formatter read the name directly. A helper
## returning the first field by reference still writes to that field.
## Sharing it with the input would overwrite the name before it is read.
##
## 添字が異なるので、先頭の欄に書き込みながら次の欄から名前を読める。
## 関数が先頭の欄を参照で返しても、書き込み先は同じだ。その欄を入力に
## 使うと名前を読む前に上書きしてしまうため、呼び出しが拒否される。

import std/syncio

proc label(fields: var seq[string]): var string =
  result = fields[0]

proc writeLabel(dest: var string; name: string) =
  dest = "To "
  dest.add name

proc ship() =
  var fields = @["draft", "Mina"]
  when defined(borrowConflict):
    writeLabel(label(fields), fields[0])  # rejected
  else:
    writeLabel(fields[0], fields[1])
  echo fields[0]

ship()
