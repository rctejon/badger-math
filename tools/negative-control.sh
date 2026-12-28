#!/bin/bash
# Guest: break the crate in four ways. The checker has to reject each broken copy, and with the goals that we expect.
# Usage: tools/negative-control.sh [CRATE_DIR]   Exit 0 only if all four are rejected, and the crate itself passes.
#
# Each copy gets its own crate name, so one real build proves them all side by side. The unbroken crate is in that
# build too: if it fails, a rejection says nothing.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT

cat > "$overlay/controls.py" <<'P'
"""controls.py edit CRATE OVERLAY : writes the broken copies.   controls.py judge LOG : reads the build's output."""
import re, shutil, sys
from pathlib import Path

# (what, file, text that must be there once, its replacement, function, the goals that have to stay open)
CONTROLS = [
    ("a clamp dropped in mul", "src/fx.rt",
     "Fx { raw: clamp((self.raw as i64 * other.raw as i64) >> 16) }",
     "Fx { raw: ((self.raw as i64 * other.raw as i64) >> 16) as i32 }",
     "fx-impl-Fx-mul", {"cast-result-3", "returns"}),  # the cast may not fit, and the result may be wrong
    # The hint that rests on the bound goes with it. Without the hint alone, the first of these sums is still proved.
    ("the unit bound dropped in dot3", "src/vector.rt",
     "pub fn dot3(a: Vec3, b: Vec3) -> Wide\n    requires bounded { Vec3Within specs.unit_bound a × Vec3Within specs.unit_bound b }\n"
     "    ensures { result ≡ exact3 a b }\n{\n    prove! { Dot3Fits a b };\n",
     "pub fn dot3(a: Vec3, b: Vec3) -> Wide\n    ensures { result ≡ exact3 a b }\n{\n",
     "vector-dot3", {"overflow_add-result", "overflow_add-result-2"}),
    ("a shift by 15 in mul", "src/fx.rt",
     "clamp((self.raw as i64 * other.raw as i64) >> 16)",
     "clamp((self.raw as i64 * other.raw as i64) >> 15)",
     "fx-impl-Fx-mul", {"returns"}),
    ("below may return n", "src/rng.rt",
     "((r as u128 * n as u128) >> 64) as u32",
     "((r as u128 * n as u128) >> 64) as u32 + 1",
     "rng-below", {"returns-clause-in_range", "returns-clause-scaled"}),
]

def edit(crate, overlay):
    for number in range(len(CONTROLS) + 1):
        name = f"badger_math_control{number}" if number else "badger_math"
        copy = overlay / name
        copy.mkdir()
        shutil.copy(crate / "BUILD.bazel", copy)
        for folder in ("src", "specs", "proofs", "lemmas"):
            if (crate / folder).is_dir():
                shutil.copytree(crate / folder, copy / folder)
        if number:
            what, file, old, new, _, _ = CONTROLS[number - 1]
            path = copy / file
            text = path.read_text() if path.exists() else ""
            if text.count(old) != 1:
                sys.exit(f"CONTROL {number} FAIL {what}: {file} has the text to change {text.count(old)} times, not once")
            path.write_text(text.replace(old, new))
            for path in copy.rglob("*"):
                if path.is_file():
                    path.write_text(path.read_text().replace("badger_math", name))

def open_goals(log):
    """For each crate that failed, its open goals as {function: goals}, and any other errors."""
    crates, goals, function = {}, {}, None
    for line in log.splitlines():
        if failed := re.match(r"ERROR: .*?//(badger_math\w*):", line):
            goals, others = crates.setdefault(failed[1], ({}, []))
            function = None
        elif crates and (error := re.match(r"error: (.*)", line)):
            left = re.match(r"`(\S+)` has goals that", error[1])
            function = left[1] if left else None
            if left:
                goals.setdefault(function, set())
            else:
                others.append(error[1])
        elif function and (goal := re.match(r" +goal ([^\s,]+)", line)):
            goals[function].add(goal[1])
    return crates

def judge(log):
    crates, passed = open_goals(log), 0
    for number, (what, _, _, _, function, expected) in enumerate(CONTROLS, 1):
        goals, others = crates.get(f"badger_math_control{number}", ({}, []))
        if goals == {function: expected} and not others:
            passed += 1
            print(f"CONTROL {number} PASS rejected: {what}: open in {function}: {', '.join(sorted(expected))}")
        else:
            print(f"CONTROL {number} FAIL {what}: expected only {sorted(expected)} of {function}, got {goals or 'no open goal'} {others}")
    print(f"{passed} of {len(CONTROLS)} rejected as expected")
    return passed == len(CONTROLS)

if sys.argv[1] == "edit":
    edit(Path(sys.argv[2]), Path(sys.argv[3]))
else:
    sys.exit(0 if judge(Path(sys.argv[2]).read_text()) else 1)
P
python3 -I "$overlay/controls.py" edit "$crate" "$overlay" || exit 2

n=badger_math_control
build() { (cd "$rattle" && bazel build --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress "$@"); }
build --keep_going //badger_math:badger_math //${n}1:${n}1 //${n}2:${n}2 //${n}3:${n}3 //${n}4:${n}4 > "$overlay/log" 2>&1
python3 -I "$overlay/controls.py" judge "$overlay/log"; code=$?
# By now this only looks up the unbroken crate's result.
if build //badger_math:badger_math > "$overlay/unbroken" 2>&1; then
  echo "the unbroken crate passes"
else
  echo "FAIL: the unbroken crate doesn't pass either, so the controls show nothing"; code=1
fi
[ $code = 0 ] || grep -E '^(ERROR|error)|^ +(-->|goal) ' "$overlay/log" "$overlay/unbroken" | cut -c1-300 | tail -40
exit $code
