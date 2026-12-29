say "Module 5 / step 3: apply the cluster resources on sno422 (default OperatorHub sources are disabled)"
run 'export KUBECONFIG=~/lab/sno422/install/auth/kubeconfig; oc apply -f ~/m5/cluster-resources/'
run 'oc get catalogsource -n openshift-marketplace cs-redhat-operator-index-v4-22 -o jsonpath="{.spec.image}{\"\\n\"}"'
run 'until [ "$(oc get catalogsource -n openshift-marketplace cs-redhat-operator-index-v4-22 -o jsonpath={.status.connectionState.lastObservedState})" = READY ]; do sleep 5; done; echo catalog READY'
run 'oc get packagemanifests -n openshift-marketplace -l catalog=cs-redhat-operator-index-v4-22 -o name'
say "Subscribe to the Kubernetes NMState Operator from that catalog"
run 'oc apply -f - <<YAML
apiVersion: v1
kind: Namespace
metadata:
  name: openshift-nmstate
---
apiVersion: operators.coreos.com/v1
kind: OperatorGroup
metadata:
  name: openshift-nmstate
  namespace: openshift-nmstate
spec:
  targetNamespaces: [openshift-nmstate]
---
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: kubernetes-nmstate-operator
  namespace: openshift-nmstate
spec:
  name: kubernetes-nmstate-operator
  channel: stable
  source: cs-redhat-operator-index-v4-22
  sourceNamespace: openshift-marketplace
YAML'
say "Wait for the CSV this Subscription installs (cert-manager's CSV is copied into every namespace, so name it)"
run 'until CSV=$(oc get sub -n openshift-nmstate kubernetes-nmstate-operator -o jsonpath={.status.currentCSV}) && [ -n "$CSV" ] && [ "$(oc get csv -n openshift-nmstate $CSV -o jsonpath={.status.phase} 2>/dev/null)" = Succeeded ]; do sleep 10; done; oc get csv -n openshift-nmstate $CSV'
run 'oc get pods -n openshift-nmstate'
