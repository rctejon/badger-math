#!/bin/bash
# Guest: check the source rules, then compile the crate and check its proofs. Usage: tools/check.sh [CRATE_DIR]
# It builds the crate as a package of Rattle's own workspace, so the checked `core` there is reused
# (3.4 GB and many minutes otherwise). The toolchain's tree isn't changed: the crate comes from a copy.
set -uo pipefail
crate=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2; rattle=${RATTLE_DIR:-/opt/badger/rattle/rattle}
# No way around the proofs, not even in a comment, and no float types. A decimal such as 0.5 may stand only in a line
# that is all comment.
words='unsafe|unconfined|unproved|axioms|proved *= *False|\bf(32|64)\b'
decimal='(.*[^A-Za-z0-9_.])?[0-9][0-9_]*(\.[0-9]|[eE][-+]?[0-9])'
source=$(grep -rnE '' "$crate/src" "$crate/BUILD.bazel") && [ -n "$source" ] || { echo "FAIL: couldn't read the source"; exit 2; }
if grep -E "^[^:]*:[0-9]+:.*($words)" <<< "$source" ||
  grep -vE '^[^:]*:[0-9]+:[[:space:]]*//' <<< "$source" | grep -E "^[^:]*:[0-9]+:$decimal"; then
  echo "FAIL: the source rules forbid the lines above"; exit 1
fi
# In the AnTT files: no axioms, and no holes (`?`, `?name` or `{! .. !}`), outside comments. The build refuses these too.
# A `?` inside a name, as in `get_elem?`, is no hole.
rules='(^|[^[:alnum:]_])axiom([^[:alnum:]_]|$)|Prim\.Axiom|\{!|(^|[^[:alnum:]_])\?'
folders=(); for folder in specs proofs lemmas; do [ ! -d "$crate/$folder" ] || folders+=("$crate/$folder"); done
files=$(find "${folders[@]}" -name '*.antt' | sort) && [ -n "$files" ] || { echo "FAIL: found no AnTT files"; exit 2; }
bad=0
while read -r file; do
  if found=$(sed -E 's/(^|[[:space:]])--.*//' "$file" | grep -nE "$rules"); then echo "$file:"; echo "$found"; bad=1; fi
done <<< "$files"
[ $bad = 0 ] || { echo "FAIL: the proof rules forbid the lines above"; exit 1; }
echo "source and proof rules OK: $(find "$crate/src" -type f | wc -l) source files, $(wc -l <<< "$files") AnTT files"
overlay=$(mktemp -d); trap 'rm -rf "$overlay"' EXIT
mkdir "$overlay/badger_math" && cp -r "$crate"/{BUILD.bazel,src,specs,proofs} "$overlay/badger_math" || exit 2
[ ! -d "$crate/lemmas" ] || cp -r "$crate/lemmas" "$overlay/badger_math" || exit 2
cd "$rattle" && bazel build --package_path="%workspace%:$overlay" --symlink_prefix=/ --noshow_progress //badger_math:badger_math
