import std/syncio

type Pure = proc() {.noSideEffect.}
func apply(callback: Pure) = callback()
proc noisy() = echo 42
func quiet() = discard
proc replace(callback: var proc()) = callback = noisy

let inferred = quiet
apply(inferred)
let ordinary: seq[proc()] = @[inferred]
ordinary[0]()

apply(noisy)
var slot: Pure = quiet
replace(slot)
let bad: Pure = noisy
discard cast[Pure](noisy)
