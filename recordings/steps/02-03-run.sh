say "Module 2 / step 3: build and start owh (API + UI, worker)"
run 'cd ~/operator-warehouse && ./owh/run.sh 2>&1 | grep -vE "^(STEP|-->|Copying|Writing|Storing|Getting| )" | tail -15; cd ~'
run 'podman ps --format "{{.Names}}\t{{.Status}}"'
say "A tiny helper for the API: logs in as admin with the generated password (never printed)"
run 'mkdir -p ~/.local/bin && cp operator-warehouse/infra/guide/owh-api ~/.local/bin/ && cat ~/.local/bin/owh-api'
say "Proof: admin login works, a wrong password gets 401"
run 'owh-api GET /clusters; echo'
run "curl -s -o /dev/null -w '%{http_code}\n' localhost:8080/api/v1/auth/login -H content-type:application/json -d '{\"username\":\"admin\",\"password\":\"wrong-password\"}'"
