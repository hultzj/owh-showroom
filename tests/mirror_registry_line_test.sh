#!/usr/bin/env bash
# The Module 4 install line must work when the binary already exists but the tarball is gone
# (rerun, or a reader who unpacked it earlier), and must download when the binary is missing.
set -uo pipefail
line=$(grep -m1 '^\[ -x mirror-registry/mirror-registry \]' "$(dirname "$0")/../content/modules/ROOT/pages/05-module-04-connected.adoc")
[[ -n $line ]] || { echo "FAIL: install line not found"; exit 1; }
run() { # $1 = setup: "binary-only" or "empty"
  local d; d=$(mktemp -d); cd "$d"
  mkdir bin; printf '#!/bin/sh\ntouch mirror-registry.tar.gz\n' > bin/curl
  printf '#!/bin/sh\n[ -f mirror-registry.tar.gz ] || exit 2\nprintf "#!/bin/sh\\necho mirror-registry version 2.0.14\\n" > mirror-registry/mirror-registry; chmod +x mirror-registry/mirror-registry\n' > bin/tar
  chmod +x bin/*
  if [[ $1 == binary-only ]]; then mkdir mirror-registry; printf '#!/bin/sh\necho mirror-registry version 2.0.14\n' > mirror-registry/mirror-registry; chmod +x mirror-registry/mirror-registry; fi
  PATH="$d/bin:$PATH" bash -c "$line" >/dev/null 2>&1; local rc=$?; cd /; rm -rf "$d"; return $rc
}
run binary-only || { echo "FAIL: binary present, tarball absent"; exit 1; }
run empty || { echo "FAIL: fresh download"; exit 1; }
echo PASS
