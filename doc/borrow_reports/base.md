# Reports that `live-borrow/base` answers

This branch adds no new rule for borrows, so it refuses none of the programs that master accepts wrongly. It has four fixes that the other branches need. Two of them belong to a report:

| Report | What was wrong | Test |
|---|---|---|
| [#911](https://github.com/planetis-m/nimony-bugs-llms/issues/911#issuecomment-8220903335) (one comment of it) | a proc with side effects could be passed as a `.noSideEffect` one | `tests/nimony/errmsgs/tcallbackpurity.nim` |
| [#1248](https://github.com/planetis-m/nimony-bugs-llms/issues/1248) | native: a named proc type with an `openArray` parameter failed in `nifasm` | `tests/nimony/misc/tprocvar.nim` |

For the other two no report was found: a view in an array that is passed to an inline iterator (`tests/nimony/borrows/tview_holder.nim`), and the call of a closure that is picked from a captured array (`tests/nimony/closures/tclosure_captured_callee.nim`).

It also has two fixes for the reload of a running program, which are not in the tracker: `tests/live/view-moved` and `tests/live/source-changed`.
