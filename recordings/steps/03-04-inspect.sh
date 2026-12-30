say "Module 3 / step 4: look inside the package"
run 'owh-api GET /packages | jq -c ".[] | {name, type, size, checksum: .checksum[0:23]}"'
run 'PKG=$(owh-api GET /packages | jq -r ".[] | select(.name==\"sno422-base\") | .id")'
say "Download it the way the UI does: a one-minute ticket link, streamed straight to disk"
run 'URL=$(owh-api POST /packages/$PKG/ticket | jq -r .url); curl -s -o sno422-base.tar.gz "http://localhost:8080$URL"; ls -lh sno422-base.tar.gz'
say "The file name on the server is its sha256: verify it"
run 'sha256sum sno422-base.tar.gz; owh-api GET /packages/$PKG | jq -r .checksum'
run 'tar -tzf sno422-base.tar.gz | grep -v "^blobs/sha256/." ; tar -tzf sno422-base.tar.gz | grep -c "^blobs/sha256/."'
run 'tar -xzOf sno422-base.tar.gz README.txt'
run 'tar -xzOf sno422-base.tar.gz digest-lock.json | jq -r "keys[]" | head -12'
say "What owh recorded in PostgreSQL for this package (used later for deltas)"
run 'owh-api GET /packages/$PKG | jq "{blobs, images: (.images | length), catalogs: [.images[] | select(.kind==\"catalog\") | .source]}"'
