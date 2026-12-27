#!/bin/bash
# Guest: compile the crate and check its proofs. Usage: tools/check.sh [CRATE_DIR]
# It builds the crate as a package of Rattle's own workspace, so the checked `core` there is reused
# (3.4 GB and many minutes otherwise). The toolchain's tree isn't changed: the crate comes from a copy.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd); rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
mkdir "$overlay/badger_math" && cp -r "$crate"/{BUILD.bazel,src,specs,proofs} "$overlay/badger_math" || exit 2
cd "$rattle" && bazel build --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress //badger_math:badger_math
