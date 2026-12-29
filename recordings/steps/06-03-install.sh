say "Module 6 / step 3: on the disconnected host, push the delta where the base already went"
run 'REG=registry.owh.internal:8443; sha256sum -c sno422-delta-loki.tar.gz.sha256; rm -rf ~/m6 && mkdir -p ~/m6/store && tar -xzf sno422-delta-loki.tar.gz -C ~/m6/store'
run 'podman run --rm --network host --security-opt label=disable --user 0 -v ~/m6:/work -v ~/.config/lab/pull-secret.json:/auth.json:ro -v /etc/pki/ca-trust/extracted:/etc/pki/ca-trust/extracted:ro localhost/owh:latest mirror --from file:///work/store --to docker://$REG/owh --authfile /auth.json --resources /work/cluster-resources > m6.log 2>&1; echo "exit=$?"; grep -c "^pushed" m6.log; grep "^pushed.*loki" m6.log | cut -d@ -f1; tail -1 m6.log'
say "Apply: the CatalogSource moves to the new pinned catalog, which now lists three operators"
run 'export KUBECONFIG=~/lab/sno422/install/auth/kubeconfig; oc apply -f ~/m6/cluster-resources/'
run 'oc get catalogsource -n openshift-marketplace cs-redhat-operator-index-v4-22 -o jsonpath="{.spec.image}{\"\\n\"}"'
run 'sleep 15; until [ "$(oc get catalogsource -n openshift-marketplace cs-redhat-operator-index-v4-22 -o jsonpath={.status.connectionState.lastObservedState})" = READY ]; do sleep 5; done; oc get packagemanifests -n openshift-marketplace -l catalog=cs-redhat-operator-index-v4-22 -o name'
say "Subscribe to the Loki Operator (stable-6.7)"
run 'oc apply -f - <<YAML
apiVersion: v1
kind: Namespace
metadata:
  name: openshift-operators-redhat
---
apiVersion: operators.coreos.com/v1
kind: OperatorGroup
metadata:
  name: openshift-operators-redhat
  namespace: openshift-operators-redhat
spec: {}
---
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: loki-operator
  namespace: openshift-operators-redhat
spec:
  name: loki-operator
  channel: stable-6.7
  source: cs-redhat-operator-index-v4-22
  sourceNamespace: openshift-marketplace
YAML'
run 'until CSV=$(oc get sub -n openshift-operators-redhat loki-operator -o jsonpath={.status.currentCSV}) && [ -n "$CSV" ] && [ "$(oc get csv -n openshift-operators-redhat $CSV -o jsonpath={.status.phase} 2>/dev/null)" = Succeeded ]; do sleep 10; done; echo "$CSV Succeeded"'
say "The operators installed earlier are untouched"
run "oc get csv -A -l '!olm.copiedFrom' -o custom-columns=NAMESPACE:.metadata.namespace,CSV:.metadata.name,PHASE:.status.phase"
