# Reports that `live-borrow/all` answers

28 programs of 17 reports that master accepts are refused now. For 14 of the reports these are all of their programs.

| Report | Accepted before | Refused now | Still accepted |
|---|---|---|---|
| [#273](https://github.com/planetis-m/nimony-bugs-llms/issues/273) (design question) | a write through `p = addr o` while a view of `o.a` is live | `ptr_alias_asg.nim` |  |
| [#305](https://github.com/planetis-m/nimony-bugs-llms/issues/305) | a view of a local leaves in an object, a closure or a global | `escape_closure.nim`, `escape_global.nim` |  |
| [#306](https://github.com/planetis-m/nimony-bugs-llms/issues/306) | a returned view of a parameter that is not the first | `first_param_pick.nim` |  |
| [#423](https://github.com/planetis-m/nimony-bugs-llms/issues/423) (design question) | a returned closure that captured a `var` or `openArray` parameter | `var_dangle.nim`, `oa_escape.nim` |  |
| [#834](https://github.com/planetis-m/nimony-bugs-llms/issues/834) | a view returned from a `var` first parameter borrowed nothing | `var_first_view.nim`, `var_first_tok.nim` |  |
| [#835](https://github.com/planetis-m/nimony-bugs-llms/issues/835) | `p = P(x: ..., y: ... p.y ...)` lost the borrow of `x` | `self_derived_reassign.nim` |  |
| [#837](https://github.com/planetis-m/nimony-bugs-llms/issues/837) | an object with a view, declared before the type of its field, borrowed nothing | `hasview_order.nim` |  |
| [#916](https://github.com/planetis-m/nimony-bugs-llms/issues/916) | a view stored with its object in a field or a `seq` lost its borrow | `view_field_assign.nim`, `block2.nim` |  |
| [#981](https://github.com/planetis-m/nimony-bugs-llms/issues/981) | a loop over an iterator did not borrow its argument | `inline_oa.nim`, `closure_oa.nim` |  |
| [#1245](https://github.com/planetis-m/nimony-bugs-llms/issues/1245) | a view of a temporary array outlives it | `view_block_int.nim`, `view_result.nim`, `view_threadvar.nim` |  |
| [#1253](https://github.com/planetis-m/nimony-bugs-llms/issues/1253) | `upd(B(e), B(e))`: the alias check missed a converted variable | `alias_distinct.nim`, `alias_same.nim` |  |
| [#1508](https://github.com/planetis-m/nimony-bugs-llms/issues/1508) | a loop over a `string` did not borrow it | `string_loop.nim`, `string_element.nim` |  |
| [#1510](https://github.com/planetis-m/nimony-bugs-llms/issues/1510) | `(s, n) = ...` was not checked against the borrows of `s` | `tuple_dest.nim`, `tuple_loop.nim` |  |
| [#1511](https://github.com/planetis-m/nimony-bugs-llms/issues/1511) | `put(s, s[0])`: the alias check missed a `var openArray` parameter | `var_openarray.nim` |  |
| [#1521](https://github.com/planetis-m/nimony-bugs-llms/issues/1521) (design question) | `replace(s[0], s[0])`: the alias check missed `var T` results | `lost_write.nim`, `same_element.nim` | `field_of_result.nim` |
| [#1526](https://github.com/planetis-m/nimony-bugs-llms/issues/1526) (design question) | a later argument frees what an earlier one refers to | `closure_arg.nim` | `ref_arg.nim` |
| [#1587](https://github.com/planetis-m/nimony-bugs-llms/issues/1587) | a view of a local assigned to `result` in a tuple assignment | `block1.nim` |  |

## Still accepted

38 programs of 25 reports. Some of them can also be fixed by a copy instead of an error.

| Report | Programs |
|---|---|
| [#163](https://github.com/planetis-m/nimony-bugs-llms/issues/163) | `iter_var_through_ref.nim` |
| [#171](https://github.com/planetis-m/nimony-bugs-llms/issues/171) | `distinct_accessor.nim`, `pointer_accessor.nim` |
| [#190](https://github.com/planetis-m/nimony-bugs-llms/issues/190) | `loopvar_elem_via_call.nim` |
| [#303](https://github.com/planetis-m/nimony-bugs-llms/issues/303) | `iter_hold.nim`, `iter_realloc.nim` |
| [#334](https://github.com/planetis-m/nimony-bugs-llms/issues/334) | `alias.nim` |
| [#525](https://github.com/planetis-m/nimony-bugs-llms/issues/525) | `local_inferred_var_tuple.nim` |
| [#534](https://github.com/planetis-m/nimony-bugs-llms/issues/534) | `tuple_first_param_view.nim`, `viewobj_first_param.nim` |
| [#565](https://github.com/planetis-m/nimony-bugs-llms/issues/565) | `ensuremove_seq_elem.nim` |
| [#618](https://github.com/planetis-m/nimony-bugs-llms/issues/618) | `valalias.nim` |
| [#638](https://github.com/planetis-m/nimony-bugs-llms/issues/638) | `d03_ctor.nim` |
| [#640](https://github.com/planetis-m/nimony-bugs-llms/issues/640) | `m02_pluseq.nim`, `m03_varargpass.nim`, `m04_swap.nim`, `m05_tupasgn.nim` |
| [#957](https://github.com/planetis-m/nimony-bugs-llms/issues/957) | `var_result_generic_obj.nim` |
| [#1073](https://github.com/planetis-m/nimony-bugs-llms/issues/1073) | `copy_child.nim` |
| [#1084](https://github.com/planetis-m/nimony-bugs-llms/issues/1084) | `mv_local.nim` |
| [#1194](https://github.com/planetis-m/nimony-bugs-llms/issues/1194) | `alias_inheritable.nim`, `alias_range.nim` |
| [#1474](https://github.com/planetis-m/nimony-bugs-llms/issues/1474) | `yield_second.nim` |
| [#1509](https://github.com/planetis-m/nimony-bugs-llms/issues/1509) | `global_view.nim`, `global_view_proc.nim` |
| [#1512](https://github.com/planetis-m/nimony-bugs-llms/issues/1512) | `ref_fields.nim`, `ref_locals.nim` |
| [#1513](https://github.com/planetis-m/nimony-bugs-llms/issues/1513) | `union_view.nim` |
| [#1521](https://github.com/planetis-m/nimony-bugs-llms/issues/1521) | `field_of_result.nim` |
| [#1525](https://github.com/planetis-m/nimony-bugs-llms/issues/1525) | `ctor_tuple.nim`, `ctor_object.nim`, `ctor_array.nim` |
| [#1526](https://github.com/planetis-m/nimony-bugs-llms/issues/1526) | `ref_arg.nim` |
| [#1537](https://github.com/planetis-m/nimony-bugs-llms/issues/1537) | `assign.nim`, `refill.nim` |
| [#1578](https://github.com/planetis-m/nimony-bugs-llms/issues/1578) | `same_ref.nim`, `same_seq.nim` |
| [#1586](https://github.com/planetis-m/nimony-bugs-llms/issues/1586) | `block1.nim` |

## How this was counted

On 2026-12-31 the tracker [planetis-m/nimony-bugs-llms](https://github.com/planetis-m/nimony-bugs-llms/issues) had 1587 reports. 70 of them have programs that a borrow check should refuse, 143 programs in all. Nimony master (e64b87bc) accepts 66 of these, from 40 reports. A program counts as refused now when master accepts it and this branch reports a borrow error at the line that the report is about, with `nimony check`, also with `-d:release`.

This says that the bad program no longer compiles. It does not say that the report can be closed: some of them ask for a decision about the language, and some of the bugs could also be fixed by making a copy. The programs were chosen by reading, so some may be missing.
