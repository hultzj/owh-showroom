say "Module 4 / step 1: a connected Quay next to owh (mirror-registry, single host)"
run '[ -x mirror-registry/mirror-registry ] || { curl -sfL -o mirror-registry.tar.gz https://mirror.openshift.com/pub/cgw/mirror-registry/latest/mirror-registry-amd64.tar.gz && mkdir -p mirror-registry && tar -xzf mirror-registry.tar.gz -C mirror-registry; }; ./mirror-registry/mirror-registry --version'
say "Generate the Quay password into a 0600 file; it is masked in all output below"
run '[ -s ~/.config/owh/quay-password ] || (umask 077; openssl rand -hex 16 > ~/.config/owh/quay-password)'
run 'QUAY=$(hostname -f):8443; echo $QUAY'
run '(cd mirror-registry && sudo ./mirror-registry install --quayHostname $QUAY --quayRoot /srv/quay --initUser owh --initPassword "$(cat ~/.config/owh/quay-password)") 2>&1 | sed "s/$(cat ~/.config/owh/quay-password)/********/g" | grep -E "Quay is available|PLAY RECAP|failed=" | tail -3'
say "Trust Quay's CA on the host (owh mounts the host trust store), then log in for pushes"
run 'sudo cp /srv/quay/quay-rootCA/rootCA.pem /etc/pki/ca-trust/source/anchors/connected-quay.pem && sudo update-ca-trust'
say "Log in to the auth file owh reads (rootless podman defaults to \$XDG_RUNTIME_DIR, which owh does not see)"
run 'podman login --authfile ~/.config/containers/auth.json -u owh --password-stdin $QUAY < ~/.config/owh/quay-password'
run '(cd operator-warehouse && ./owh/run.sh > /dev/null 2>&1) && curl -s https://$QUAY/health/instance | jq -c .data.services'
