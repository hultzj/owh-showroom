say "Module 4 / step 5: pull through the rh-proxy org and warm it with the images in digest-lock.json"
run 'Q=$(hostname -f):8443; AUTH=--authfile=$HOME/.config/containers/auth.json'
run 'tar -xzOf sno422-base.tar.gz digest-lock.json | jq -r "keys[] | select(startswith(\"registry.redhat.io/\"))" | sed -E "s/:[^/@]+@/@/" > rh-refs.txt; wc -l < rh-refs.txt'
say "Each digest resolves through rh-proxy; on a first request Quay fetches it from registry.redhat.io and keeps a copy"
run 'ok=0; bad=0; while read -r ref; do if skopeo inspect $AUTH --raw "docker://$Q/rh-proxy/${ref#registry.redhat.io/}" >/dev/null 2>&1; then ok=$((ok+1)); else bad=$((bad+1)); echo "FAILED $ref"; fi; done < rh-refs.txt; echo "cached=$ok failed=$bad"'
say "Pull one image's layers through the proxy too (layers are cached as they stream)"
run 'REF=$(grep cert-manager-operator-rhel9 rh-refs.txt | head -1); rm -rf /tmp/pt; time skopeo copy -q $AUTH "docker://$Q/rh-proxy/${REF#registry.redhat.io/}" dir:/tmp/pt && du -sh /tmp/pt'
say "Same digest from the proxy and from Red Hat"
run 'skopeo inspect $AUTH --format "{{.Digest}}" "docker://$Q/rh-proxy/${REF#registry.redhat.io/}"; echo "${REF#*@}"'
say "Negative control: an image that does not exist upstream is refused by the proxy"
run 'out=$(skopeo inspect $AUTH --raw docker://$Q/rh-proxy/cert-manager/no-such-image:latest 2>&1); echo "exit=$? ${out##*: }"'
say "A connected cluster would use the proxy with an IDMS like this (shown, not applied here)"
run 'cat <<YAML
apiVersion: config.openshift.io/v1
kind: ImageDigestMirrorSet
metadata:
  name: rh-proxy
spec:
  imageDigestMirrors:
  - source: registry.redhat.io
    mirrors:
    - $Q/rh-proxy
YAML'
