#!/usr/bin/env bash
# recordings/scan.sh must flag every secret shape it claims to, pass clean output, and fail on bad input.
set -uo pipefail
scan=$(dirname "$0")/../recordings/scan.sh
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
cast() { python3 -c 'import json,sys; print(json.dumps({"version":2,"width":80,"height":24})); print(json.dumps([0.1,"o",sys.argv[1]]))' "$1" > "$d/$2.cast"; }
fail=0
expect() { "$scan" "$d/$2.cast" >/dev/null 2>&1; local rc=$?; [[ $rc == "$1" ]] || { echo "FAIL $2: exit $rc, want $1"; fail=1; }; }
cast '{"auths":{"r":{"auth":"dXNlcjpwYXNz"}}}' auth;          expect 1 auth
cast '-----BEGIN OPENSSH PRIVATE KEY-----' key;              expect 1 key
cast 'POSTGRES_PASSWORD=s3cretvalue' pg;                      expect 1 pg
cast 'password: hunter2secret' pw;                            expect 1 pw
cast 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiJ9.sig' jwt;    expect 1 jwt
cast 'sha256~AbCdEf0123456789' ocptoken;                      expect 1 ocptoken
cast 'token: abc123' token;                                   expect 1 token
cast "$(head -c 60 /dev/zero | tr '\0' 'A')" b64;             expect 1 b64
cast 'pushed r@sha256:2030b6da34d0f2dd356d3e0edc1d58203a886b68d3a8638a8dacc5cf3383c6e2' digest; expect 0 digest
cast 'Quay is available with credentials (owh, ********)' masked; expect 0 masked
cast 'authorization: Bearer abcdefghijklmnop1234' bearer;   expect 1 bearer
python3 -c 'import json; print(json.dumps({"version":2,"width":80,"height":24}))' > "$d/empty.cast"; expect 1 empty
expect 1 missing                                              # no such file
"$scan" >/dev/null 2>&1; [[ $? == 2 ]] || { echo "FAIL: no arguments"; fail=1; }
((fail)) || echo PASS; exit $fail
