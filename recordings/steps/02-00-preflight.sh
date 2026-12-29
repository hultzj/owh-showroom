say "Pre-flight on the builder: OS, tools, disk, and the Red Hat registries it must reach"
run 'cat /etc/redhat-release; podman --version; rpm -q jq; df -h --output=avail,target ~ | tail -1'
run 'for h in registry.redhat.io quay.io registry.connect.redhat.com mirror.openshift.com; do printf "%-30s %s\n" $h "$(curl -s -o /dev/null -m 10 -w %{http_code} https://$h/)"; done'
run 'test -s ~/.config/owh/pull-secret.json && stat -c "%a %n" ~/.config/owh/pull-secret.json && jq -r ".auths | keys | join(\" \")" ~/.config/owh/pull-secret.json'
