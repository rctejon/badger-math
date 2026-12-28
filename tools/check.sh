#!/bin/bash
# Guest: check the source rules, then compile the crate and check its proofs. Usage: tools/check.sh [CRATE_DIR]
# It builds the crate as a package of Rattle's own workspace, so the checked `core` there is reused
# (3.4 GB and many minutes otherwise). The toolchain's tree isn't changed: the crate comes from a copy.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
# No way around the proofs, and no floats, not even in a comment.
rules='unsafe|unconfined|unproved|axioms|proved *= *False|\bf(32|64)\b|(^|[^A-Za-z0-9_.])[0-9][0-9_]*(\.[0-9]|[eE][-+]?[0-9])'
grep -rnE "$rules" "$crate/src" "$crate/BUILD.bazel"
case $? in
  0) echo "FAIL: the source rules forbid the lines above"; exit 1 ;;
  1) echo "source rules OK" ;;
  *) echo "FAIL: couldn't read the source"; exit 2 ;;
esac
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
mkdir "$overlay/badger_math" && cp -r "$crate"/{BUILD.bazel,src,specs,proofs} "$overlay/badger_math" || exit 2
cd "$rattle" && bazel build --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress //badger_math:badger_math
