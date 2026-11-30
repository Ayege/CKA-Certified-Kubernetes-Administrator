#!/bin/bash
# ---- shared setup prelude (generated from tools/lib/prelude.sh — edit there, then run tools/sync.py) ----
LOG=/var/log/scenario-setup.log
exec >>"$LOG" 2>&1
set -x
export KUBECONFIG=/root/.kube/config
rm -f /tmp/scenario-ready /tmp/scenario-failed
# foreground.sh blocks the terminal until this marker exists, so always write it — even on failure.
trap 'touch /tmp/scenario-ready' EXIT
fail() { echo "$*" >> /tmp/scenario-failed; }
retry() { # retry <attempts> <cmd...>
  local n=$1; shift
  for _ in $(seq 1 "$n"); do "$@" && return 0; sleep 5; done
  fail "gave up after $n attempts: $*"; return 1
}
wait_for_cluster() {
  local ok=""
  for _ in $(seq 1 180); do
    local nodes; nodes=$(kubectl get nodes --no-headers 2>/dev/null)
    if [ -n "$nodes" ] && ! echo "$nodes" | grep -qv " Ready"; then ok=1; break; fi
    sleep 2
  done
  [ -z "$ok" ] && { fail "cluster did not become Ready within 6 minutes"; return 1; }
  kubectl -n kube-system wait --for=condition=Ready pod -l k8s-app=kube-dns --timeout=180s || true
}
wait_node() { # wait_node <name> — for 2-node images, where node01 can register late
  for _ in $(seq 1 120); do
    kubectl get node "$1" --no-headers 2>/dev/null | grep -q " Ready" && return 0
    sleep 2
  done
  fail "node $1 did not become Ready"; return 1
}
wait_pods() { # wait_pods <namespace> — every pod in it Ready
  kubectl -n "$1" wait --for=condition=Ready pod --all --timeout=240s || fail "pods in namespace $1 not Ready"
}
wait_deploy() { # wait_deploy <namespace> <deployment>
  kubectl -n "$1" rollout status "deploy/$2" --timeout=300s || fail "deployment $1/$2 not available"
}
ensure_tools() {
  command -v jq >/dev/null 2>&1 || \
    (DEBIAN_FRONTEND=noninteractive apt-get update -qq; \
     DEBIAN_FRONTEND=noninteractive apt-get install -y -qq jq) || true
}
install_aliases() {
grep -q "CKA exam aliases" /root/.bashrc 2>/dev/null && return 0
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
# ---- end prelude ----

ensure_tools
wait_for_cluster
wait_node node01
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
