#!/bin/bash
wait_for_cluster() {
  for _ in $(seq 1 90); do
    kubectl get nodes 2>/dev/null | grep -q " Ready" && return 0
    sleep 2
  done
  return 1
}
ensure_tools() {
  command -v jq >/dev/null 2>&1 || \
    (DEBIAN_FRONTEND=noninteractive apt-get update -qq >/dev/null 2>&1; \
     DEBIAN_FRONTEND=noninteractive apt-get install -y -qq jq >/dev/null 2>&1) || true
}
install_aliases() {
cat >> /root/.bashrc <<'ALIASEOF'

# ---- CKA exam aliases ----
alias k=kubectl
alias kn='kubectl config set-context --current --namespace'
export do='--dry-run=client -o yaml'
export now='--force --grace-period=0'
source <(kubectl completion bash)
complete -o default -F __start_kubectl k
export KUBE_EDITOR=vim
ALIASEOF
}
untaint_cp() { kubectl taint nodes --all node-role.kubernetes.io/control-plane- >/dev/null 2>&1 || true; }

ensure_tools
wait_for_cluster
install_aliases
untaint_cp
kubectl create ns exercise-05 >/dev/null 2>&1
kubectl -n exercise-05 run frontend --image=nginx:1.27 --labels=role=frontend >/dev/null 2>&1
kubectl -n exercise-05 run backend  --image=nginx:1.27 --labels=role=backend  >/dev/null 2>&1
kubectl -n exercise-05 run attacker --image=nginx:1.27 --labels=role=attacker >/dev/null 2>&1
kubectl -n exercise-05 expose pod backend --port=80 >/dev/null 2>&1
touch /tmp/scenario-ready
