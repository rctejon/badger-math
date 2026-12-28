#!/bin/bash
# Guest: build this test, proofs included, and run it. Usage: tests/trig/run.sh [SUFFIX]
# SUFFIX names the copies of the crates in the overlay, so that worktrees don't collide.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); crate=$(cd "$here/../.." && pwd)
math=badger_math${1:-}; test=${math}_trig; ws=${WS:-/opt/badger/ws}
for pair in "$crate:$math" "$here:$test"; do
  to=$ws/${pair#*:}; mkdir -p "$to"
  rsync -a --delete --include='/BUILD.bazel' --include='/src/***' --include='/specs/***' --include='/proofs/***' --include='/lemmas/***' --exclude='*' "${pair%%:*}/" "$to/"
  [ "$math" = badger_math ] || grep -rlZ badger_math "$to" | xargs -0 -r sed -i "s/badger_math/$math/g"
done
cd "${RATTLE_DIR:-/opt/badger/rattle/rattle}"
bazel build "--package_path=%workspace%:$ws" --symlink_prefix=/ --noshow_progress "//$test:$test" 2>&1 | grep -v '^  /' >&2
program=$(ls "$(bazel info --package_path="%workspace%:$ws" bazel-bin 2>/dev/null)/$test/$test")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
python3 -I "$here/reference.py" sines > "$work/sines"
"$program" sweep "$work/sines"
# The test has to notice one wrong value: the last cosine, off by one step.
awk 'NR == 65536 { $2 -= 1 } { print }' "$work/sines" > "$work/bad"
if "$program" sweep "$work/bad" > "$work/out" 2>&1; then echo "FAIL: a wrong table passed"; exit 1; fi
grep -q 'cosine E = nearest value: 1 mismatches' "$work/out" && echo "PASS: one wrong value in the table is found"
python3 -I "$here/reference.py" points > "$work/points"
"$program" atan2 "$work/points" > "$work/answers"
python3 -I "$here/reference.py" judge "$work/points" "$work/answers"
