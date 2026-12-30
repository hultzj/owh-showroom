say "Cleanup / step 3: remove the connected Quay. First, what mirror-registry runs"
run "sudo systemctl list-units 'quay-*' --no-legend"
run '(cd mirror-registry && sudo ./mirror-registry uninstall --quayRoot /srv/quay --autoApprove) 2>&1 | grep -oE "level=(info|error) msg=.*" | tail -2'
run "sudo rm -f /etc/pki/ca-trust/source/anchors/connected-quay.pem && sudo update-ca-trust; sudo systemctl reset-failed 'quay-*' 2>/dev/null; true"
say "Nothing of Quay is left running"
run "sudo systemctl list-units 'quay-*' --no-legend; sudo podman ps -a --format '{{.Names}}'; ls -d /srv/quay 2>&1"
