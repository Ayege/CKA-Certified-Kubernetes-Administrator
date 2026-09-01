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
kubectl create ns exercise-23 >/dev/null 2>&1
TOTAL=$(kubectl get nodes -o json | jq -r '[.items[] | .status.allocatable.cpu | if test("m$") then (rtrimstr("m")|tonumber) else (tonumber*1000) end] | add')
BIG=$(( TOTAL * 60 / 100 ))
[ "$BIG" -lt 600 ] && BIG=600
echo "$BIG" > /opt/.orig-cpu
cat <<EOF | kubectl apply -f - >/dev/null 2>&1
apiVersion: apps/v1
kind: Deployment
metadata: {name: sized-app, namespace: exercise-23}
spec:
  replicas: 3
  selector:
    matchLabels: {app: sized-app}
  template:
    metadata:
      labels: {app: sized-app}
    spec:
      containers:
      - name: app
        image: nginx:1.27
        resources:
          requests: {cpu: "${BIG}m", memory: "512Mi"}
EOF
touch /tmp/scenario-ready
