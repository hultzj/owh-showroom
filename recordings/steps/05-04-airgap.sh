say "Module 5 / step 4: prove the air gap from the node itself"
say "The node cannot reach Red Hat or the internet, so those images came from the local Quay"
run 'ssh -q core@192.168.130.22 "curl -sS -m 5 -o /dev/null https://registry.redhat.io; curl -sS -m 5 -o /dev/null https://1.1.1.1; curl -s -m 5 -o /dev/null -w \"registry.owh.internal: HTTP %{http_code}\n\" https://registry.owh.internal:8443/health/instance"'
