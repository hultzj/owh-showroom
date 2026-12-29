say "Module 4 / step 3: check what landed in the connected Quay"
run 'Q=$(hostname -f):8443/owh; AUTH=--authfile=$HOME/.config/containers/auth.json'
run 'skopeo list-tags $AUTH docker://$Q/redhat/redhat-operator-index | jq -c .Tags'
say "The pin tag (v4.22-<digest12>) points at the same catalog manifest as v4.22"
run 'for t in v4.22 $(skopeo list-tags $AUTH docker://$Q/redhat/redhat-operator-index | jq -r ".Tags[] | select(test(\"-\"))"); do echo "$t $(skopeo inspect $AUTH --format "{{.Digest}}" docker://$Q/redhat/redhat-operator-index:$t)"; done'
say "Every image in digest-lock.json must resolve in Quay by the same digest"
run 'tar -xzOf sno422-base.tar.gz digest-lock.json | jq -r "keys[]" > refs.txt; wc -l < refs.txt'
run 'ok=0; bad=0; while read -r ref; do r=$(sed -E "s/:[^/@]+@/@/" <<< "${ref#*/}"); if skopeo inspect $AUTH --raw "docker://$Q/$r" >/dev/null 2>&1; then ok=$((ok+1)); else bad=$((bad+1)); echo "MISSING $r"; fi; done < refs.txt; echo "present=$ok missing=$bad"'
say "Negative control: a digest that was never pushed is refused"
run 'out=$(skopeo inspect $AUTH --raw docker://$Q/cert-manager/cert-manager-operator-rhel9@sha256:$(printf "%064d" 0) 2>&1); echo "exit=$? ${out##*: }"'
