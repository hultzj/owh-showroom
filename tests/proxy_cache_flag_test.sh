#!/usr/bin/env bash
# The Module 4 proxy-cache line must leave exactly one FEATURE_PROXY_CACHE: true, whatever was there.
set -uo pipefail
line=$(grep -m1 '^CFG=/srv/quay/quay-config/config.yaml' "$(dirname "$0")/../content/modules/ROOT/pages/05-module-04-connected.adoc")
[[ -n $line ]] || { echo "FAIL: line not found"; exit 1; }
for start in "FEATURE_PROXY_CACHE: false" "FEATURE_PROXY_CACHE: true" ""; do
  f=$(mktemp); printf 'A: 1\n%s\nB: 2\n' "$start" > "$f"
  # Run against the temp file with sudo stubbed out (and GNU/BSD sed -i difference handled).
  bash -c "sudo() { \"\$@\"; }; sed() { if [[ \$1 == -i ]]; then shift; command sed -i '' \"\$@\" 2>/dev/null || command sed -i \"\$@\"; else command sed \"\$@\"; fi; }; ${line//\/srv\/quay\/quay-config\/config.yaml/$f}" >/dev/null
  [[ $(grep -c '^FEATURE_PROXY_CACHE:' "$f") == 1 && $(grep -c '^FEATURE_PROXY_CACHE: true$' "$f") == 1 ]] || { echo "FAIL from '$start'"; cat "$f"; exit 1; }
  rm -f "$f"
done
echo PASS
