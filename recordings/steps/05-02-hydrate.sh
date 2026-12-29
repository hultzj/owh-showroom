say "Module 5 / step 2: on the disconnected host, owh pushes the package into the disconnected Quay"
run 'REG=registry.owh.internal:8443; rm -rf ~/m5; mkdir -p ~/m5/store && tar -xzf sno422-base.tar.gz -C ~/m5/store && ls ~/m5/store'
say "Same owh image, no network beyond the local Quay: --from file:// reads the package's blob store"
run 'podman run --rm --network host --security-opt label=disable --user 0 -v ~/m5:/work -v ~/.config/lab/pull-secret.json:/auth.json:ro -v /etc/pki/ca-trust/extracted:/etc/pki/ca-trust/extracted:ro localhost/owh:latest mirror --from file:///work/store --to docker://$REG/owh --authfile /auth.json --resources /work/cluster-resources 2>&1 | tail -4'
run 'ls ~/m5/cluster-resources'
run 'skopeo list-tags --authfile ~/.config/lab/pull-secret.json docker://$REG/owh/redhat/redhat-operator-index | jq -c .Tags'
