say "Cleanup / step 4: delete the sno422 packages through the owh API"
run "owh-api GET /packages | jq -r '.[] | \"\\(.id) \\(.name)\"'"
run "for id in \$(owh-api GET /packages | jq -r '.[] | select(.name | startswith(\"sno422-\")) | .id'); do owh-api DELETE /packages/\$id; done; owh-api GET /packages | jq -r '.[].name'"
say "Remove the downloaded files"
run 'rm -rf sno422-*.tar.gz* owh-image.tar.gz refs.txt rh-refs.txt bad-isc.yaml neg.log ~/delta; ls -d sno422-* owh-image.tar.gz ~/delta 2>&1'
