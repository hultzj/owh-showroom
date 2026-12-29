#!/usr/bin/env bash
# Every exercise embeds a video, every embedded video exists, and every recorded MP4 is used.
set -uo pipefail
cd "$(dirname "$0")/.."
pages=content/modules/ROOT/pages; att=content/modules/ROOT/assets/attachments; fail=0
for f in "$pages"/0[3-9]-module-*.adoc; do
  awk -v f="$f" '
    function close_ex() { if (ex != "" && !vid) { print f ": " ex " has no video"; bad = 1 } }
    /^== / { close_ex(); ex = ($0 ~ /^== Exercise/) ? $0 : ""; vid = 0; next }
    /^video::/ { vid = 1 }
    END { close_ex(); exit bad }' "$f" || fail=1
done
used=$(grep -ho 'video::{videos}/[^[]*' "$pages"/*.adoc | sed 's#video::{videos}/##' | sort -u)
for v in $used; do [[ -s $att/$v ]] || { echo "missing video file: $v"; fail=1; }; done
for m in "$att"/*.mp4; do grep -qx "$(basename "$m")" <<<"$used" || { echo "unused video: $(basename "$m")"; fail=1; }; done
((fail)) || echo "PASS ($(wc -w <<<"$used" | tr -d ' ') videos)"; exit $fail
