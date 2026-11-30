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
cat > /usr/local/bin/remaining <<'TIMEREOF'
#!/bin/bash
S=$(cat /opt/.exam-start 2>/dev/null || echo 0)
L=$(cat /opt/.exam-length 2>/dev/null || echo 35)
E=$(( L*60 - ( $(date +%s) - S ) ))
if [ $E -le 0 ]; then echo "TIME IS UP. Finish the task you are on, then score yourself."; exit 0; fi
printf 'Time remaining: %02d:%02d\n' $((E/60)) $((E%60))
TIMEREOF
chmod +x /usr/local/bin/remaining
date +%s > /opt/.exam-start
echo 40 > /opt/.exam-length
untaint_cp
kubectl create ns apps >/dev/null 2>&1
kubectl create ns locked >/dev/null 2>&1
kubectl -n apps create deployment api --image=nginx:1.25 --replicas=4 >/dev/null 2>&1
kubectl create deployment resilient --image=nginx:1.27 --replicas=3 >/dev/null 2>&1
wait_deploy apps api
wait_deploy default resilient
# watch for a drain so Q4 can verify the step actually happened
( while true; do
    kubectl get node node01 -o jsonpath='{.spec.unschedulable}' 2>/dev/null | grep -q true && touch /opt/.drained
    sleep 5
  done ) >/dev/null 2>&1 &
# Q5 sabotage script, written here instead of shipped as a Killercoda asset.
cat > /opt/break2.sh <<'BREAKEOF'
#!/bin/bash
# Q5 sabotage. Do not read this file before attempting the question.
set -e
ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 node01 '
  cp /var/lib/kubelet/config.yaml /opt/kubelet-config.yaml.orig 2>/dev/null
  systemctl stop kubelet
  sed -i "s|^staticPodPath:.*|staticPodPath: /etc/kubernetes/manifests-typo|" /var/lib/kubelet/config.yaml
  sed -i "s|^  cacheTTL:.*|  cacheTTL: 0s\nauthentication-broken: true|" /var/lib/kubelet/config.yaml
  systemctl start kubelet' >/dev/null 2>&1 || true
touch /opt/.broke2
echo
echo "Something has gone wrong on a node. Find it."
BREAKEOF
chmod +x /opt/break2.sh
