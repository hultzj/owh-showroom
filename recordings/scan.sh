#!/usr/bin/env bash
# scan.sh CAST... : fail if a recording shows anything secret-shaped. Run before committing videos.
rc=0
[[ $# -gt 0 ]] || { echo "usage: scan.sh CAST..." >&2; exit 2; }
for c in "$@"; do
  [[ -s $c ]] || { echo "cannot read $c" >&2; rc=1; continue; } # a missing cast must never pass
  # Rebuild the screen text from output events, then look for credentials.
  text=$(jq -rs '.[1:][] | select(.[1] == "o") | .[2]' "$c" 2>/dev/null || python3 -c 'import json,sys
for l in open(sys.argv[1]).readlines()[1:]:
  e=json.loads(l)
  if e[1]=="o": sys.stdout.write(e[2])' "$c")
  [[ -n ${text//[[:space:]]/} ]] || { echo "no output events in $c" >&2; rc=1; continue; } # nothing to judge is not a pass
  text=$(sed -E 's/[0-9a-f]{64}/<hex>/g' <<<"$text") # digests and container IDs are not secrets
  if grep -nEi '"auth" *: *"|BEGIN [A-Z ]*PRIVATE KEY|POSTGRES(QL)?_PASSWORD=|password[=:] *[^ *"]{6,}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}|[Bb]earer +[A-Za-z0-9._~+/-]{16,}|sha256~|token: *[A-Za-z0-9]|[A-Za-z0-9+/]{60,}={0,2}' <<<"$text" ; then
    echo "SECRET-SHAPED OUTPUT in $c" >&2; rc=1
  fi
done
exit $rc
