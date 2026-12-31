#!/bin/sh
# From the Nimony root with bin/nimony built for the current branch:
#   examples/borrow/try.sh list
#   examples/borrow/try.sh run 01-base 1
#   examples/borrow/try.sh run 01-base 2
#   examples/borrow/try.sh reject 01-base
#   examples/borrow/try.sh check
# The conflict is checked without running an invalid program.
set -eu
usage() { sed -n '3,7s/^#   //p' "$0" >&2; exit 2; }
cd "$(dirname "$0")/../.."
root=examples/borrow
list() {
  for dir in "$root"/[0-9][0-9]-*; do
    [ ! -d "$dir" ] || basename "$dir"
  done
}
case "${1-}" in
  list) [ "$#" -eq 1 ] || usage; list; exit ;;
  check) [ "$#" -eq 1 ] || usage ;;
  run|reject)
    case "${2-}" in ''|*[!0-9a-z-]*) usage ;; esac
    [ -f "$root/$2/step2.nim" ] || usage
    if [ "$1" = run ]; then
      [ "$#" -eq 3 ] || usage
      case "$3" in 1|2) ;; *) usage ;; esac
    else
      [ "$#" -eq 2 ] || usage
    fi ;;
  *) usage ;;
esac
[ -x bin/nimony ] || { echo "Build bin/nimony for this branch first." >&2; exit 2; }
work=$(mktemp -d "${TMPDIR:-/tmp}/borrow.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
run_step() {
  if ! bin/nimony n --silentMake --parallelBuild:2 --stdcache:"$work/std" --nimcache:"$work/cache" \
    --out:"$work/example" "$root/$1/step$2.nim" >"$work/build" 2>&1; then
    cat "$work/build" >&2
    exit 1
  fi
  "$work/example"
}
reject_step() {
  src=$root/$1/step2.nim
  line=$(awk '/# rejected$/ { print NR }' "$src")
  status=0
  bin/nimony check --silentMake --parallelBuild:2 --stdcache:"$work/std" --nimcache:"$work/cache" -d:borrowConflict "$src" >"$work/log" 2>&1 || status=$?
  if [ "$status" -eq 1 ] && [ -n "$line" ] &&
    [ "$(grep -c ' Error: ' "$work/log")" -eq 1 ] &&
    grep -F "step2.nim($line, " "$work/log" | grep -E ' Error: .*(borrowed|aliases|borrow of)'; then
    return
  fi
  cat "$work/log" >&2
  echo "Expected a borrow diagnostic at $src line $line." >&2
  exit 1
}
case "$1" in
  run) run_step "$2" "$3" ;;
  reject) reject_step "$2" ;;
  check)
    for name in $(list); do
      for step in 1 2; do
        run_step "$name" "$step" >"$work/actual"
        diff -u "$root/$name/step$step.output" "$work/actual"
      done
      reject_step "$name" >/dev/null
      echo "$name OK"
    done ;;
esac
