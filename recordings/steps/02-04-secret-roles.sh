say "Module 2 / step 4: hand owh the pull secret, then check the roles"
say "Upload from the file: the secret goes in encrypted (AES-GCM); only registry names come back"
run 'owh-api PUT /settings/pull-secret @$HOME/.config/owh/pull-secret.json | jq .'
say "Proof it is encrypted at rest: the stored bytes do not contain the text auths"
run "podman exec owh-postgres psql -U owh -d owh -tAc \"select key, length(value), position('auths'::bytea in value) as found from settings\""
say "Negative control: a viewer can read but not change anything"
run 'openssl rand -base64 18 > ~/.config/owh/viewer-password && chmod 600 ~/.config/owh/viewer-password'
run 'podman exec -i owh-serve owh user --role viewer viewer < ~/.config/owh/viewer-password'
run "VTOKEN=\$(jq -n --rawfile pw ~/.config/owh/viewer-password '{username:\"viewer\",password:(\$pw|rtrimstr(\"\\n\"))}' | curl -sf localhost:8080/api/v1/auth/login -H content-type:application/json -d @- | jq -r .access_token)"
run "curl -s -w ' HTTP %{http_code}\n' -X POST localhost:8080/api/v1/clusters -H \"authorization: Bearer \$VTOKEN\" -H content-type:application/json -d '{\"name\":\"nope\"}'"
say "Load the operator catalogs (OCP 4.20, 4.22, 5.0) into PostgreSQL; this runs as a job"
run 'owh-api POST /catalog/sync | jq -c .'
run 'sleep 20; owh-api GET /catalog/sync | jq -c .'
