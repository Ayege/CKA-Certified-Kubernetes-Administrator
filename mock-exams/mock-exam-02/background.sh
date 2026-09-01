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
kubectl -n apps rollout status deploy/api --timeout=150s >/dev/null 2>&1
kubectl rollout status deploy/resilient --timeout=150s >/dev/null 2>&1
# watch for a drain so Q4 can verify the step actually happened
( while true; do
    kubectl get node node01 -o jsonpath='{.spec.unschedulable}' 2>/dev/null | grep -q true && touch /opt/.drained
    sleep 5
  done ) >/dev/null 2>&1 &
touch /tmp/scenario-ready
