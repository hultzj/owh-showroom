say "Cleanup / step 1: list what the guide installed on sno422"
run 'export KUBECONFIG=~/lab/sno422/install/auth/kubeconfig; oc get sub -n openshift-nmstate; oc get sub -n openshift-operators-redhat'
say "Remove Loki: Subscription, CSV, namespace"
run 'oc delete sub -n openshift-operators-redhat loki-operator --ignore-not-found
oc delete csv -n openshift-operators-redhat -l operators.coreos.com/loki-operator.openshift-operators-redhat --ignore-not-found
oc delete ns openshift-operators-redhat --ignore-not-found --timeout=5m'
say "Remove NMState the same way"
run 'oc delete sub -n openshift-nmstate kubernetes-nmstate-operator --ignore-not-found
oc delete csv -n openshift-nmstate -l operators.coreos.com/kubernetes-nmstate-operator.openshift-nmstate --ignore-not-found
oc delete ns openshift-nmstate --ignore-not-found --timeout=5m'
run 'oc get ns openshift-nmstate openshift-operators-redhat'
say "cert-manager and the pinned catalog stay"
run "oc get csv -A -l '!olm.copiedFrom' -o custom-columns=NAMESPACE:.metadata.namespace,CSV:.metadata.name,PHASE:.status.phase; oc get catalogsource -n openshift-marketplace"
say "Remove the files carried to the disconnected host"
run 'rm -rf ~/m5 ~/m6 ~/m6.log ~/sno422-*.tar.gz*; ls -d ~/m5 ~/m6 ~/sno422-* 2>&1'
