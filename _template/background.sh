#!/bin/bash
wait_for_cluster() {
  for _ in $(seq 1 90); do
    kubectl get nodes 2>/dev/null | grep -q " Ready" && return 0
    sleep 2
  done
  return 1
}
wait_for_cluster
command -v jq >/dev/null 2>&1 || apt-get install -y -qq jq >/dev/null 2>&1
kubectl taint nodes --all node-role.kubernetes.io/control-plane- >/dev/null 2>&1 || true
# seed or sabotage here
touch /tmp/scenario-ready
