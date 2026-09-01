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
for _ in $(seq 1 60); do
  kubectl -n kube-system get pod -l component=kube-apiserver 2>/dev/null | grep -q Running && break
  sleep 2
done
M=/etc/kubernetes/manifests/kube-apiserver.yaml
mkdir -p /opt/.scenario
grep -oP '(?<=--etcd-servers=)\S+' "$M" > /opt/.scenario/correct-etcd
cp "$M" /opt/.scenario/kube-apiserver.yaml.orig
sed -i 's|--etcd-servers=\S*|--etcd-servers=https://10.31.4.9:2381|' "$M"
systemctl restart kubelet >/dev/null 2>&1
touch /tmp/scenario-broken
touch /tmp/scenario-ready
