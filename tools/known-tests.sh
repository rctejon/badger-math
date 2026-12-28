#!/bin/bash
# Guest: build the known-value tests against the crate, and run them. Usage: tools/known-tests.sh [CRATE_DIR]
# Exit 0 only if every check passes.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
mkdir "$overlay/badger_math" "$overlay/badger_math_known" &&
  cp -r "$crate"/{BUILD.bazel,src,specs,proofs} "$overlay/badger_math" &&
  cp -r "$crate"/tests/known/. "$overlay/badger_math_known" || exit 2
[ ! -d "$crate/lemmas" ] || cp -r "$crate/lemmas" "$overlay/badger_math" || exit 2
cd "$rattle" && bazel run --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress --ui_event_filters=-info \
  //badger_math_known:badger_math_known
