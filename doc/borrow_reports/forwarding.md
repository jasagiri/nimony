# Reports that `live-borrow/forwarding` answers

7 programs of 4 reports, on top of the 20 programs of 12 reports in [views.md](views.md).

| Report | Accepted before | Refused now | Still accepted |
|---|---|---|---|
| [#1253](https://github.com/planetis-m/nimony-bugs-llms/issues/1253) | `upd(B(e), B(e))`: the alias check missed a converted variable | `alias_distinct.nim`, `alias_same.nim` |  |
| [#1508](https://github.com/planetis-m/nimony-bugs-llms/issues/1508) | a loop over a `string` did not borrow it | `string_loop.nim`, `string_element.nim` |  |
| [#1511](https://github.com/planetis-m/nimony-bugs-llms/issues/1511) | `put(s, s[0])`: the alias check missed a `var openArray` parameter | `var_openarray.nim` |  |
| [#1521](https://github.com/planetis-m/nimony-bugs-llms/issues/1521) (design question) | `replace(s[0], s[0])`: the alias check missed `var T` results | `lost_write.nim`, `same_element.nim` | `field_of_result.nim` |

[views.md](views.md) says how this was counted.
