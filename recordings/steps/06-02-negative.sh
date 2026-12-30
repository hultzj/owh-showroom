say "Module 6 / step 3: a delta refuses to land where its parent never went"
say "Negative control: push the delta to a registry that never received the base"
run 'rm -rf ~/delta && mkdir -p ~/delta/store && tar -xzf sno422-delta-loki.tar.gz -C ~/delta/store'
run 'podman run --rm --network host --security-opt label=disable --user 0 -v ~/delta:/work -v ~/.config/containers/auth.json:/auth.json:ro -v /etc/pki/ca-trust/extracted:/etc/pki/ca-trust/extracted:ro localhost/owh:latest mirror --from file:///work/store --to docker://$(hostname -f):5000/never-had-the-base --authfile /auth.json > neg.log 2>&1; echo "exit=$?"; grep -m1 -o "blob sha256:.*" neg.log'
say "Carry the delta (about a quarter of the base) to the disconnected host"
run 'sha256sum sno422-delta-loki.tar.gz > sno422-delta-loki.tar.gz.sha256; time scp -q sno422-delta-loki.tar.gz sno422-delta-loki.tar.gz.sha256 lab:'
