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
cat > /opt/restore-containerd.sh <<'EOF'
#!/bin/bash
# Revert node01 to containerd if the cri-dockerd switch went wrong.
set -x
ssh -o StrictHostKeyChecking=no node01 '
  sed -i "s|--container-runtime-endpoint=[^ \"]*|--container-runtime-endpoint=unix:///run/containerd/containerd.sock|" /var/lib/kubelet/kubeadm-flags.env
  systemctl daemon-reload
  systemctl restart kubelet'
kubectl uncordon node01
echo "node01 reverted to containerd. Give it 60 seconds to report Ready."
EOF
chmod +x /opt/restore-containerd.sh
touch /tmp/scenario-ready
