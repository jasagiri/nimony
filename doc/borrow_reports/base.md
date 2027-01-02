# Reports that `live-borrow/base` answers

This branch adds no new rule for borrows. It applies the rules of master to the elements of a tuple assignment, which refuses the programs of one report. Four more fixes are what the other branches need, and two of them belong to a report:

| Report | What was wrong | Test |
|---|---|---|
| [#1510](https://github.com/planetis-m/nimony-bugs-llms/issues/1510) | `(s, n) = (@[4], 1)` was not checked against a view of `s`, a pending argument or what the right-hand side moves | `tests/nimony/borrows/topenarray_borrow_errors.nim` |
| [#911](https://github.com/planetis-m/nimony-bugs-llms/issues/911#issuecomment-8220903335) (one comment of it) | a proc with side effects could be passed as a `.noSideEffect` one | `tests/nimony/errmsgs/tcallbackpurity.nim` |
| [#1248](https://github.com/planetis-m/nimony-bugs-llms/issues/1248) | native: a named proc type with an `openArray` parameter failed in `nifasm` | `tests/nimony/misc/tprocvar.nim` |

For the other two no report was found: a view in an array that is passed to an inline iterator (`tests/nimony/borrows/tview_holder.nim`), and the call of a closure that is picked from a captured array (`tests/nimony/closures/tclosure_captured_callee.nim`).
