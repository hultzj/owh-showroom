say "Pre-flight on the disconnected host: cluster version, and the default OperatorHub sources must be off"
run 'export KUBECONFIG=~/lab/sno422/install/auth/kubeconfig'
run "oc get clusterversion -o jsonpath='{.items[0].status.desired.version}{\"\\n\"}'"
run "oc get operatorhub cluster -o jsonpath='{.spec.disableAllDefaultSources}{\"\\n\"}'"
