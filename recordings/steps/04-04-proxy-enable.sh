say "Module 4 / step 4: turn on Quay's proxy cache feature (mirror-registry ships with it off)"
run 'CFG=/srv/quay/quay-config/config.yaml; sudo sed -i "/^FEATURE_PROXY_CACHE:/d" $CFG && echo "FEATURE_PROXY_CACHE: true" | sudo tee -a $CFG'
run 'sudo systemctl restart quay-app'
run 'until curl -sf https://$(hostname -f):8443/health/instance >/dev/null; do sleep 5; done; curl -s https://$(hostname -f):8443/health/instance | jq -c .data.services'
