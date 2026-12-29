say "Module 6 / step 2: what the delta holds compared with the base"
run 'for n in sno422-base sno422-delta-loki; do ID=$(owh-api GET /packages | jq -r ".[] | select(.name==\"$n\") | .id"); owh-api GET /packages/$ID | jq -c "{name, type, size, images: (.images|length), blobs}"; done'
run 'DID=$(owh-api GET /packages | jq -r ".[] | select(.name==\"sno422-delta-loki\") | .id"); URL=$(owh-api POST /packages/$DID/ticket | jq -r .url); curl -s -o sno422-delta-loki.tar.gz "http://localhost:8080$URL"; ls -lh sno422-delta-loki.tar.gz'
run 'tar -xzOf sno422-delta-loki.tar.gz README.txt | grep -A1 -i delta'
