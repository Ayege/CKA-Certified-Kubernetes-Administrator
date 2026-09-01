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
for ns in frontend backend database; do
  kubectl create ns $ns >/dev/null 2>&1
  kubectl label ns $ns name=$ns --overwrite >/dev/null 2>&1
done
kubectl -n frontend run frontend-web   --image=nginx:1.27 --labels=tier=frontend >/dev/null 2>&1
kubectl -n backend  run backend-api    --image=nginx:1.27 --labels=tier=backend  >/dev/null 2>&1
kubectl -n database run database-redis --image=redis:7    --labels=tier=database >/dev/null 2>&1
kubectl -n frontend expose pod frontend-web   --port=80   >/dev/null 2>&1
kubectl -n backend  expose pod backend-api    --port=8080 --target-port=80 >/dev/null 2>&1
kubectl -n database expose pod database-redis --port=6379 >/dev/null 2>&1
touch /tmp/scenario-ready
