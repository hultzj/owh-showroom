#!/usr/bin/env bash
# Every operator-warehouse path the guide's commands use must exist in the owh source the reader copies.
set -uo pipefail
cd "$(dirname "$0")/.."
src=${OWH_SRC:-../operator-warehouse}
[[ -d $src/owh ]] || { echo "FAIL: no owh source at $src (set OWH_SRC)"; exit 1; }
paths=$( { grep -oh 'operator-warehouse/[A-Za-z0-9_./-]*' content/modules/ROOT/pages/*.adoc | sed 's#operator-warehouse/##'
           grep -oh '\./owh/[A-Za-z0-9_.-]*' content/modules/ROOT/pages/*.adoc | sed 's#^\./##'; } | sed 's#[.,)]*$##' | sort -u)
fail=0
for p in $paths; do
  [[ -e $src/$p ]] || { echo "missing in $src: $p"; fail=1; continue; }
  # --tracked: also require the file to be committed, i.e. present in a fresh clone.
  [[ ${1:-} != --tracked ]] || git -C "$src" ls-files --error-unmatch "$p" >/dev/null 2>&1 || { echo "not committed in $src: $p"; fail=1; }
done
((fail)) || echo "PASS ($(wc -w <<<"$paths" | tr -d ' ') paths: $(tr '\n' ' ' <<<"$paths"))"; exit $fail
