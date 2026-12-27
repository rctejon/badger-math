#!/bin/bash
# Guest: the checker has to reject add_sat without its lower clamp. Works on a copy, on the VM's disk.
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cp -r "$here"/{BUILD.bazel,src,specs,proofs} "$work"
python3 -I - "$work/src/lib.rt" <<'P' || exit 2
import sys
path = sys.argv[1]; text = open(path).read()
clamp = "    } else if s < i32::MIN as i64 {\n        i32::MIN\n"
assert text.count(clamp) == 1, "the lower clamp isn't where this script expects it"
open(path, "w").write(text.replace(clamp, ""))
P
out=$(bash "$here/tools/check.sh" "$work" 2>&1); code=$?
[ $code -ne 0 ] || { echo "FAIL: the broken add_sat was accepted"; exit 1; }
# It has to fail on an open goal of add_sat, not on a missing toolchain or a syntax error.
grep -q "\`add_sat\` has goals that its tactic doesn't prove" <<< "$out" || { echo "FAIL: it failed for another reason"; tail -40 <<< "$out"; exit 1; }
echo "PASS: rejected"; grep -iE 'error|goal' <<< "$out" | head -20
