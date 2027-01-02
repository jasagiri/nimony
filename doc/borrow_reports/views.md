# Reports that `live-borrow/views` answers

20 programs of 12 reports that master accepts are refused now.

| Report | Accepted before | Refused now | Still accepted |
|---|---|---|---|
| [#305](https://github.com/planetis-m/nimony-bugs-llms/issues/305) | a view of a local leaves in an object, a closure or a global | `escape_closure.nim`, `escape_global.nim` |  |
| [#306](https://github.com/planetis-m/nimony-bugs-llms/issues/306) | a returned view of a parameter that is not the first | `first_param_pick.nim` |  |
| [#423](https://github.com/planetis-m/nimony-bugs-llms/issues/423) (design question) | a returned closure that captured a `var` or `openArray` parameter | `var_dangle.nim`, `oa_escape.nim` |  |
| [#834](https://github.com/planetis-m/nimony-bugs-llms/issues/834) | a view returned from a `var` first parameter borrowed nothing | `var_first_view.nim`, `var_first_tok.nim` |  |
| [#835](https://github.com/planetis-m/nimony-bugs-llms/issues/835) | `p = P(x: ..., y: ... p.y ...)` lost the borrow of `x` | `self_derived_reassign.nim` |  |
| [#837](https://github.com/planetis-m/nimony-bugs-llms/issues/837) | an object with a view, declared before the type of its field, borrowed nothing | `hasview_order.nim` |  |
| [#916](https://github.com/planetis-m/nimony-bugs-llms/issues/916) | a view stored with its object in a field or a `seq` lost its borrow | `view_field_assign.nim`, `block2.nim` |  |
| [#981](https://github.com/planetis-m/nimony-bugs-llms/issues/981) | a loop over an iterator did not borrow its argument | `inline_oa.nim`, `closure_oa.nim` |  |
| [#1245](https://github.com/planetis-m/nimony-bugs-llms/issues/1245) | a view of a temporary array outlives it | `view_block_int.nim`, `view_result.nim`, `view_threadvar.nim` |  |
| [#1510](https://github.com/planetis-m/nimony-bugs-llms/issues/1510) | `(s, n) = ...` was not checked against the borrows of `s` | `tuple_dest.nim`, `tuple_loop.nim` |  |
| [#1526](https://github.com/planetis-m/nimony-bugs-llms/issues/1526) (design question) | a later argument frees what an earlier one refers to | `closure_arg.nim` | `ref_arg.nim` |
| [#1587](https://github.com/planetis-m/nimony-bugs-llms/issues/1587) | a view of a local assigned to `result` in a tuple assignment | `block1.nim` |  |

The `closure_varargs.nim` of #981 stops at another error before the borrow check, on master as well.

## How this was counted

On 2026-12-31 the tracker [planetis-m/nimony-bugs-llms](https://github.com/planetis-m/nimony-bugs-llms/issues) had 1587 reports. 70 of them have programs that a borrow check should refuse, 143 programs in all. Nimony master (e64b87bc) accepts 66 of these, from 40 reports. A program counts as refused now when master accepts it and this branch reports a borrow error at the line that the report is about, with `nimony check`, also with `-d:release`. The results are the same on macOS arm64 and Linux x86-64.

This says that the bad program no longer compiles. It does not say that the report can be closed: some of them ask for a decision about the language, and some of the bugs could also be fixed by making a copy. The programs were chosen by reading, so some may be missing.
