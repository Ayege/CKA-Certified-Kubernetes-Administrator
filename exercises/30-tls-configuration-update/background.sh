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
kubectl create ns exercise-30 >/dev/null 2>&1
openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
  -keyout /tmp/tls.key -out /tmp/tls.crt -subj "/CN=secure-app" >/dev/null 2>&1
kubectl -n exercise-30 create secret tls secure-app-tls --cert=/tmp/tls.crt --key=/tmp/tls.key >/dev/null 2>&1
cat <<'EOF' | kubectl apply -f - >/dev/null 2>&1
apiVersion: v1
kind: ConfigMap
metadata: {name: nginx-tls-conf, namespace: exercise-30}
data:
  default.conf: |
    server {
      listen 8443 ssl;
      server_name secure-app;
      ssl_certificate     /etc/nginx/tls/tls.crt;
      ssl_certificate_key /etc/nginx/tls/tls.key;
      ssl_protocols TLSv1.3;
      location / { return 200 "secure\n"; }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: secure-app, namespace: exercise-30}
spec:
  replicas: 1
  selector:
    matchLabels: {app: secure-app}
  template:
    metadata:
      labels: {app: secure-app}
    spec:
      containers:
      - name: nginx
        image: nginx:1.27
        ports: [{containerPort: 8443}]
        volumeMounts:
        - {name: conf, mountPath: /etc/nginx/conf.d}
        - {name: tls,  mountPath: /etc/nginx/tls, readOnly: true}
      volumes:
      - name: conf
        configMap: {name: nginx-tls-conf}
      - name: tls
        secret: {secretName: secure-app-tls}
---
apiVersion: v1
kind: Service
metadata: {name: secure-app, namespace: exercise-30}
spec:
  selector: {app: secure-app}
  ports: [{port: 8443, targetPort: 8443}]
EOF
kubectl -n exercise-30 rollout status deploy/secure-app --timeout=150s >/dev/null 2>&1
touch /tmp/scenario-ready
