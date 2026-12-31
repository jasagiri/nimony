import std/borrowregions

proc check(k: int) =
  var data = @[1, 2]
  let parts = data.splitAtMut(k)
  discard parts.right.len

check(-1)
