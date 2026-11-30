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
L=$(cat /opt/.exam-length 2>/dev/null || echo 120)
E=$(( L*60 - ( $(date +%s) - S ) ))
if [ $E -le 0 ]; then echo "TIME IS UP. Finish the task you are on, then submit."; exit 0; fi
printf 'Time remaining: %02d:%02d\n' $((E/60)) $((E%60))
TIMEREOF
chmod +x /usr/local/bin/remaining
date +%s > /opt/.exam-start
echo 120 > /opt/.exam-length
untaint_cp
mkdir -p /opt/.scenario
SSHN="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=15 node01"

# ---------- Q8 (node01, slowest part): Docker engine + the cri-dockerd .deb, in parallel ----------
# The real exam host already runs Docker; here we install it so cri-docker.service has an engine.
cat > /tmp/q8-node01.sh <<'Q8EOF'
set -x
export DEBIAN_FRONTEND=noninteractive
command -v dockerd >/dev/null 2>&1 || { apt-get update -qq && apt-get install -y -qq docker.io; }
systemctl enable --now docker
curl -fsSL --retry 5 -o /root/cri-dockerd.deb \
  https://github.com/Mirantis/cri-dockerd/releases/download/v0.3.20/cri-dockerd_0.3.20.3-0.debian-bullseye_amd64.deb
test -s /root/cri-dockerd.deb
Q8EOF
( for _ in 1 2 3; do $SSHN 'bash -s' < /tmp/q8-node01.sh && exit 0; sleep 10; done
  fail "Q8: could not prepare Docker / ~/cri-dockerd.deb on node01" ) &
Q8PID=$!

# ---------- tooling the questions need ----------
install_helm() {
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 -o /tmp/get-helm.sh && bash /tmp/get-helm.sh
}
command -v helm >/dev/null 2>&1 || retry 5 install_helm                       # Q2
retry 10 kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml   # Q5
kubectl -n kube-system patch deployment metrics-server --type=json \
  -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
retry 10 kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.1/standard-install.yaml   # Q10
retry 10 kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.0/cert-manager.crds.yaml   # Q6
kubectl wait --for=condition=Established --timeout=120s \
  crd/gatewayclasses.gateway.networking.k8s.io crd/gateways.gateway.networking.k8s.io crd/httproutes.gateway.networking.k8s.io \
  || fail "Gateway API CRDs not established"
kubectl wait --for=condition=Established --timeout=120s crd/certificates.cert-manager.io || fail "cert-manager CRDs not established"

for ns in mariadb relative-fawn autoscale cert-manager priority echo-sound frontend backend relative nginx-static patch-ns; do
  kubectl create ns "$ns" >/dev/null 2>&1
done
mkdir -p /mnt/data/mariadb
$SSHN 'mkdir -p /mnt/data/mariadb' || true

# Q15: self-signed certificate for the nginx TLS endpoint
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /tmp/q15.key -out /tmp/q15.crt \
  -subj "/CN=ckaquestion.k8s.local" >/dev/null 2>&1
kubectl -n nginx-static create secret tls nginx-tls --cert=/tmp/q15.crt --key=/tmp/q15.key >/dev/null 2>&1
# Q10: self-signed certificate the Ingress (and later the Gateway) terminates TLS with
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout /tmp/q10.key -out /tmp/q10.crt \
  -subj "/CN=gateway.web.k8s.local/O=web" >/dev/null 2>&1
kubectl -n default create secret tls web-tls --cert=/tmp/q10.crt --key=/tmp/q10.key >/dev/null 2>&1
rm -f /tmp/q15.key /tmp/q15.crt /tmp/q10.key /tmp/q10.crt

cat > /opt/.scenario/seed.yaml <<'EOF'
# ---------- Q13: the current default StorageClass (Q1's PV uses it too) ----------
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: standard
  annotations: {storageclass.kubernetes.io/is-default-class: "true"}
provisioner: rancher.io/local-path
volumeBindingMode: Immediate
reclaimPolicy: Delete
---
# ---------- Q1: the retained PV left behind when the deployment and PVC were deleted ----------
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mariadb-pv
  labels: {app: mariadb}
spec:
  capacity: {storage: 250Mi}
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: standard
  hostPath: {path: /mnt/data/mariadb}
---
# ---------- Q3: app writing a log file, no sidecar yet ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: wordpress, namespace: default, labels: {app: wordpress}}
spec:
  replicas: 1
  selector: {matchLabels: {app: wordpress}}
  template:
    metadata: {labels: {app: wordpress}}
    spec:
      containers:
      - name: wordpress
        image: busybox:1.36
        command: ["/bin/sh", "-c"]
        args: ["mkdir -p /var/log; while true; do echo \"$(date) WordPress is running...\" >> /var/log/wordpress.log; sleep 5; done"]
---
# ---------- Q4: 3 replicas with an init container, no resources yet, pinned to controlplane ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: wordpress, namespace: relative-fawn}
spec:
  replicas: 3
  selector: {matchLabels: {app: wordpress}}
  template:
    metadata: {labels: {app: wordpress}}
    spec:
      nodeSelector: {kubernetes.io/hostname: controlplane}
      initContainers:
      - name: init-setup
        image: busybox:1.36
        command: ["sh", "-c", "echo 'Preparing environment...' && sleep 5"]
      containers:
      - name: wordpress
        image: wordpress:6.7-apache
        ports: [{containerPort: 80}]
---
# ---------- Q5: deployment to autoscale ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: apache-deployment, namespace: autoscale}
spec:
  replicas: 1
  selector: {matchLabels: {app: apache}}
  template:
    metadata: {labels: {app: apache}}
    spec:
      containers:
      - name: apache
        image: httpd:2.4-alpine
        ports: [{containerPort: 80}]
        resources:
          requests: {cpu: 100m}
          limits: {cpu: 200m}
---
apiVersion: v1
kind: Service
metadata: {name: apache-deployment, namespace: autoscale}
spec:
  selector: {app: apache}
  ports: [{port: 80, targetPort: 80}]
---
# ---------- Q7: user-defined PriorityClasses and the deployment to patch ----------
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata: {name: user-critical}
value: 1000
globalDefault: false
description: "Highest user-defined priority class"
---
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata: {name: batch-low}
value: 300
globalDefault: false
description: "Low priority for batch work"
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: busybox-logger, namespace: priority}
spec:
  replicas: 1
  selector: {matchLabels: {app: busybox-logger}}
  template:
    metadata: {labels: {app: busybox-logger}}
    spec:
      containers:
      - name: busybox
        image: busybox:1.36
        command: ["sh", "-c", "while true; do echo 'logging...'; sleep 5; done"]
---
# ---------- Q10: the Ingress to migrate, its backend, and a GatewayClass ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: web-deployment, namespace: default}
spec:
  replicas: 2
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec:
      containers:
      - {name: web, image: "nginx:1.27-alpine", ports: [{containerPort: 80}]}
---
apiVersion: v1
kind: Service
metadata: {name: web-service, namespace: default}
spec:
  selector: {app: web}
  ports: [{name: http, port: 80, targetPort: 80}]
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web
  namespace: default
  annotations: {nginx.ingress.kubernetes.io/rewrite-target: /}
spec:
  tls:
  - hosts: [gateway.web.k8s.local]
    secretName: web-tls
  rules:
  - host: gateway.web.k8s.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port: {number: 80}
---
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata: {name: nginx-class}
spec:
  controllerName: example.net/nginx-gateway-controller
---
# ---------- Q11: echo server ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: echo, namespace: echo-sound}
spec:
  replicas: 1
  selector: {matchLabels: {app: echo}}
  template:
    metadata: {labels: {app: echo}}
    spec:
      containers:
      - {name: echo, image: "registry.k8s.io/echoserver:1.10", ports: [{containerPort: 8080}]}
---
# ---------- Q12: frontend and backend ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: backend-deployment, namespace: backend}
spec:
  replicas: 1
  selector: {matchLabels: {app: backend}}
  template:
    metadata: {labels: {app: backend}}
    spec:
      containers:
      - {name: backend, image: "nginx:1.27-alpine", ports: [{containerPort: 80}]}
---
apiVersion: v1
kind: Service
metadata: {name: backend-service, namespace: backend}
spec:
  selector: {app: backend}
  ports: [{port: 80, targetPort: 80}]
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: frontend-deployment, namespace: frontend}
spec:
  replicas: 1
  selector: {matchLabels: {app: frontend}}
  template:
    metadata: {labels: {app: frontend}}
    spec:
      containers:
      - {name: frontend, image: "curlimages/curl:8.10.1", command: ["sleep", "infinity"]}
---
# ---------- Q14: deployment without a declared port ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: nodeport-deployment, namespace: relative}
spec:
  replicas: 2
  selector: {matchLabels: {app: nodeport-deployment}}
  template:
    metadata: {labels: {app: nodeport-deployment}}
    spec:
      containers:
      - {name: nginx, image: "nginx:1.27-alpine"}
---
# ---------- Q15: nginx serving TLS 1.2 and 1.3 ----------
apiVersion: v1
kind: ConfigMap
metadata: {name: nginx-config, namespace: nginx-static}
data:
  nginx.conf: |
    events {}
    http {
      server {
        listen 443 ssl;
        ssl_certificate /etc/nginx/tls/tls.crt;
        ssl_certificate_key /etc/nginx/tls/tls.key;
        ssl_protocols TLSv1.2 TLSv1.3;
        location / {
          return 200 "Hello TLS\n";
        }
      }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: nginx-static, namespace: nginx-static}
spec:
  replicas: 1
  selector: {matchLabels: {app: nginx-static}}
  template:
    metadata: {labels: {app: nginx-static}}
    spec:
      containers:
      - name: nginx
        image: nginx:1.27
        ports: [{containerPort: 443}]
        volumeMounts:
        - {name: config, mountPath: /etc/nginx/nginx.conf, subPath: nginx.conf}
        - {name: tls, mountPath: /etc/nginx/tls, readOnly: true}
      volumes:
      - name: config
        configMap: {name: nginx-config}
      - name: tls
        secret: {secretName: nginx-tls}
---
apiVersion: v1
kind: Service
metadata: {name: nginx-static, namespace: nginx-static}
spec:
  selector: {app: nginx-static}
  ports: [{port: 443, targetPort: 443}]
---
# ---------- Q16: limits too low ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: resource-app, namespace: patch-ns}
spec:
  replicas: 2
  selector: {matchLabels: {app: resource-app}}
  template:
    metadata: {labels: {app: resource-app}}
    spec:
      containers:
      - name: nginx
        image: nginx:1.27-alpine
        resources:
          requests: {cpu: 100m, memory: 128Mi}
          limits: {cpu: 200m, memory: 256Mi}
EOF
retry 5 kubectl apply -f /opt/.scenario/seed.yaml

# Q7: remember the expected answer (one below the highest user-defined class)
kubectl get priorityclass -o json | jq '[.items[] | select(.metadata.name|startswith("system-")|not) | .value] | max - 1' \
  > /opt/.scenario/q7-want

# Q1: the deployment manifest to repair (claimName left blank)
cat > /root/mariadb-deploy.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mariadb
  namespace: mariadb
spec:
  replicas: 1
  selector:
    matchLabels:
      app: mariadb
  template:
    metadata:
      labels:
        app: mariadb
    spec:
      containers:
      - name: mariadb
        image: mariadb:10.6
        env:
        - name: MARIADB_ROOT_PASSWORD
          value: rootpass
        volumeMounts:
        - name: mariadb-storage
          mountPath: /var/lib/mysql
      volumes:
      - name: mariadb-storage
        persistentVolumeClaim:
          claimName: ""
EOF

# Q12: the three candidate policies
mkdir -p /root/network-policies
cat > /root/network-policies/network-policy-1.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: policy-x
  namespace: backend
spec:
  podSelector: {}
  ingress:
  - {}
  policyTypes:
  - Ingress
EOF
cat > /root/network-policies/network-policy-2.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: policy-y
  namespace: backend
spec:
  podSelector:
    matchLabels:
      app: backend
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: frontend
    - ipBlock:
        cidr: 172.16.0.0/16
    ports:
    - protocol: TCP
      port: 80
  policyTypes:
  - Ingress
EOF
cat > /root/network-policies/network-policy-3.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: policy-z
  namespace: backend
spec:
  podSelector:
    matchLabels:
      app: backend
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: frontend
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 80
  policyTypes:
  - Ingress
EOF

# Q17 sabotage script, written here instead of shipped as a Killercoda asset.
cat > /opt/break.sh <<'BREAKEOF'
#!/bin/bash
# Q17 sabotage. Do not read this file before attempting the question.
set -e
M=/etc/kubernetes/manifests/kube-apiserver.yaml
mkdir -p /opt/.scenario
cp "$M" /opt/.scenario/kube-apiserver.yaml.orig
# "after the migration" the API server was pointed at the etcd peer port
sed -i '/--etcd-servers=/ s/:2379/:2380/g' "$M"
systemctl restart kubelet >/dev/null 2>&1 || true
touch /opt/.broke
echo
echo "The cluster is now broken. Good luck."
echo "kubectl will stop responding within about 20 seconds."
BREAKEOF
chmod +x /opt/break.sh

wait_deploy kube-system metrics-server
for ns in default relative-fawn autoscale priority echo-sound frontend backend relative nginx-static patch-ns; do wait_pods $ns; done

# Q4: what controlplane has free for the wordpress pods (allocatable minus every other pod's requests)
kubectl get node controlplane -o json > /tmp/q4-node.json
kubectl get pods -A --field-selector=spec.nodeName=controlplane -o json > /tmp/q4-pods.json
jq -n --slurpfile n /tmp/q4-node.json --slurpfile p /tmp/q4-pods.json '
  def cpu: if test("m$") then rtrimstr("m")|tonumber else tonumber*1000 end;
  def mem: if test("Ki$") then rtrimstr("Ki")|tonumber/1024 elif test("Mi$") then rtrimstr("Mi")|tonumber
    elif test("Gi$") then rtrimstr("Gi")|tonumber*1024 elif test("M$") then rtrimstr("M")|tonumber*1000000/1048576
    elif test("G$") then rtrimstr("G")|tonumber*1000000000/1048576 else tonumber/1048576 end;
  [$p[0].items[] | select(.metadata.namespace != "relative-fawn" and .status.phase != "Succeeded" and .status.phase != "Failed")
   | .spec.containers[].resources.requests // {}] as $r
  | {cpu: (($n[0].status.allocatable.cpu|cpu) - ([$r[].cpu // "0" | cpu] | add // 0) | floor),
     mem: (($n[0].status.allocatable.memory|mem) - ([$r[].memory // "0" | mem] | add // 0) | floor)}' > /tmp/q4-free.json
jq -r .cpu /tmp/q4-free.json > /opt/.scenario/q4-free-cpu
jq -r .mem /tmp/q4-free.json > /opt/.scenario/q4-free-mem

wait $Q8PID
# ---- grader (generated by tools/sync.py) ----
mkdir -p /opt/.exam/results
cat > /opt/.exam/grade.sh <<'GRADEREOF'
#!/bin/bash
# Mock Exam 04 grading rubric. Points per requirement; each question's points sum to its weight.
# Questions adapted from github.com/markdjones82/CKA-PREP-2025-v2 (custom-main).
# Embedded into background.sh by tools/sync.py — edit here, then run sync.
EXAM_NAME="Mock Exam 04"
EXAM_QUESTIONS=17
EXAM_PASS_PCT=66
EXAM_TROUBLESHOOT_Q=17
EXAM_Q1_TITLE="Reuse a retained PV (Storage)";        EXAM_Q1_POINTS=6
EXAM_Q2_TITLE="Helm template Argo CD (Cluster Arch)"; EXAM_Q2_POINTS=5
EXAM_Q3_TITLE="Sidecar container (Workloads)";        EXAM_Q3_POINTS=5
EXAM_Q4_TITLE="Resource allocation (Workloads)";      EXAM_Q4_POINTS=6
EXAM_Q5_TITLE="HorizontalPodAutoscaler (Workloads)";  EXAM_Q5_POINTS=6
EXAM_Q6_TITLE="CRDs and kubectl explain (Arch)";      EXAM_Q6_POINTS=4
EXAM_Q7_TITLE="PriorityClass (Workloads)";            EXAM_Q7_POINTS=5
EXAM_Q8_TITLE="cri-dockerd and sysctls (Arch)";       EXAM_Q8_POINTS=8
EXAM_Q9_TITLE="Taints and tolerations (Scheduling)";  EXAM_Q9_POINTS=5
EXAM_Q10_TITLE="Ingress to Gateway API (Networking)"; EXAM_Q10_POINTS=7
EXAM_Q11_TITLE="NodePort + Ingress (Networking)";     EXAM_Q11_POINTS=6
EXAM_Q12_TITLE="Pick the NetworkPolicy (Networking)"; EXAM_Q12_POINTS=4
EXAM_Q13_TITLE="Default StorageClass (Storage)";      EXAM_Q13_POINTS=5
EXAM_Q14_TITLE="NodePort Service (Networking)";       EXAM_Q14_POINTS=6
EXAM_Q15_TITLE="TLS 1.3 only (Networking)";           EXAM_Q15_POINTS=7
EXAM_Q16_TITLE="kubectl patch limits (Workloads)";    EXAM_Q16_POINTS=5
EXAM_Q17_TITLE="Troubleshooting (API server/etcd)";   EXAM_Q17_POINTS=10

node_ip() { kc get node controlplane -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}'; }
http_code() { curl -s -o /dev/null -m 5 -w '%{http_code}' "$1"; }

q1() {
  local C D
  waitfor "$WAIT" sh -c 'kubectl -n mariadb get pvc mariadb -o jsonpath="{.status.phase}" | grep -qx Bound'
  C=$(kc -n mariadb get pvc mariadb -o json 2>/dev/null)
  D=$(kc -n mariadb get deploy mariadb -o json 2>/dev/null)
  check 1 "PVC mariadb/mariadb: ReadWriteOnce, 250Mi" sh -c '
    echo "$1" | jq -e "(.spec.accessModes|index(\"ReadWriteOnce\")) and .spec.resources.requests.storage==\"250Mi\""' _ "$C"
  check 2 "PVC is Bound to the retained PV mariadb-pv" sh -c '
    echo "$1" | jq -e ".status.phase==\"Bound\" and .spec.volumeName==\"mariadb-pv\""' _ "$C"
  check 1 "~/mariadb-deploy.yaml edited: claimName is mariadb" grep -Eq 'claimName:[[:space:]]*"?mariadb"?[[:space:]]*$' /root/mariadb-deploy.yaml
  check 1 "Deployment mariadb mounts PVC mariadb" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.volumes[]? | select(.persistentVolumeClaim.claimName==\"mariadb\")] | length > 0"' _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n mariadb get deploy mariadb -o jsonpath="{.status.availableReplicas}" | grep -qx 1'
  check 1 "Deployment mariadb is available (1/1)" eq "$(kc -n mariadb get deploy mariadb -o jsonpath='{.status.availableReplicas}')" 1
}

q2() {
  local F=/root/argo-helm.yaml
  check 1 "namespace argocd exists" kc get ns argocd
  check 1 "Helm repo argocd -> https://argoproj.github.io/argo-helm" sh -c '
    helm repo list -o json 2>/dev/null | jq -e "[.[] | select(.name==\"argocd\" and (.url|rtrimstr(\"/\"))==\"https://argoproj.github.io/argo-helm\")] | length > 0"'
  check 1 "/root/argo-helm.yaml rendered from chart argo-cd 7.7.3" grep -q 'helm.sh/chart: argo-cd-7.7.3' "$F"
  check 1 "manifest targets namespace argocd" grep -Eq 'namespace:[[:space:]]*"?argocd"?' "$F"
  check 1 "manifest contains no CustomResourceDefinition" sh -c '[ -s "$1" ] && ! grep -q "kind: CustomResourceDefinition" "$1"' _ "$F"
}

q3() {
  local D; D=$(kc get deploy wordpress -n default -o json 2>/dev/null)
  # the sidecar may be a regular container or a native sidecar (initContainer, restartPolicy Always)
  local S='([.spec.template.spec.containers[]?] + [.spec.template.spec.initContainers[]? | select(.restartPolicy=="Always")]) | map(select(.name=="sidecar")) | first'
  check 1 "container sidecar uses busybox:stable" sh -c "echo \"\$1\" | jq -e '($S).image == \"busybox:stable\"'" _ "$D"
  check 1 "sidecar runs tail -f/-F /var/log/wordpress.log" sh -c "echo \"\$1\" | jq -e '(($S) | ((.command // []) + (.args // [])) | join(\" \")) | test(\"tail -[fF] /var/log/wordpress.log\")'" _ "$D"
  check 1 "wordpress and sidecar share a volume at /var/log" sh -c "echo \"\$1\" | jq -e '
    ([.spec.template.spec.containers[]? | select(.name==\"wordpress\") | .volumeMounts[]? | select(.mountPath==\"/var/log\") | .name]) as \$w |
    ([($S) | .volumeMounts[]? | select(.mountPath==\"/var/log\") | .name]) as \$s |
    (\$w|length) > 0 and (\$s|length) > 0 and (\$w[0] == \$s[0])'" _ "$D"
  check 1 "original wordpress container kept (still busybox writing the log)" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[]? | select(.name==\"wordpress\" and (((.command // []) + (.args // [])) | join(\" \") | test(\"wordpress.log\")))] | length > 0"' _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n default logs deploy/wordpress -c sidecar --tail=5 | grep -q "WordPress is running"'
  check 1 "sidecar logs show the WordPress log lines" sh -c 'kubectl -n default logs deploy/wordpress -c sidecar --tail=5 | grep -q "WordPress is running"'
}

q4() {
  local D FC FM; D=$(kc -n relative-fawn get deploy wordpress -o json 2>/dev/null)
  FC=$(cat /opt/.scenario/q4-free-cpu 2>/dev/null || echo 0); FM=$(cat /opt/.scenario/q4-free-mem 2>/dev/null || echo 0)
  local J='def cpu: if test("m$") then rtrimstr("m")|tonumber else tonumber*1000 end;
    def mem: if test("Ki$") then rtrimstr("Ki")|tonumber/1024 elif test("Mi$") then rtrimstr("Mi")|tonumber
      elif test("Gi$") then rtrimstr("Gi")|tonumber*1024 elif test("M$") then rtrimstr("M")|tonumber*1000000/1048576
      elif test("G$") then rtrimstr("G")|tonumber*1000000000/1048576 else tonumber/1048576 end;'
  check 1 "init container and main container have identical requests and limits" sh -c '
    echo "$1" | jq -e ".spec.template.spec as \$s | (\$s.initContainers|length) > 0 and ([\$s.initContainers[].resources] + [\$s.containers[].resources] | unique | length == 1)"' _ "$D"
  check 1 "cpu and memory requests and limits all set" sh -c '
    echo "$1" | jq -e ".spec.template.spec.containers[0].resources as \$r | \$r.requests.cpu and \$r.requests.memory and \$r.limits.cpu and \$r.limits.memory"' _ "$D"
  check 1 "3 x CPU request uses 50-100% of controlplane's free CPU (${FC}m)" sh -c "
    echo \"\$1\" | jq -e '$J (.spec.template.spec.containers[0].resources.requests.cpu | cpu * 3) as \$t | \$t >= ($FC * 0.5) and \$t <= $FC'" _ "$D"
  check 1 "3 x memory request uses 50-100% of controlplane's free memory (${FM}Mi)" sh -c "
    echo \"\$1\" | jq -e '$J (.spec.template.spec.containers[0].resources.requests.memory | mem * 3) as \$t | \$t >= ($FM * 0.5) and \$t <= $FM'" _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.status.availableReplicas}" | grep -qx 3'
  check 2 "scaled back to 3 replicas, all available on controlplane" sh -c '
    [ "$(echo "$1" | jq -r .spec.replicas)" = 3 ] &&
    kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.status.availableReplicas}" | grep -qx 3 &&
    [ "$(kubectl -n relative-fawn get pods -l app=wordpress --field-selector=status.phase=Running -o jsonpath="{range .items[*]}{.spec.nodeName}{\"\\n\"}{end}" | grep -cx controlplane)" -ge 3 ]' _ "$D"
}

q5() {
  local H; H=$(kc -n autoscale get hpa apache-server -o json 2>/dev/null)
  check 1 "HPA autoscale/apache-server targets Deployment apache-deployment" sh -c '
    echo "$1" | jq -e ".spec.scaleTargetRef.kind==\"Deployment\" and .spec.scaleTargetRef.name==\"apache-deployment\""' _ "$H"
  check 1 "target 50% average CPU utilisation" sh -c '
    echo "$1" | jq -e "[.spec.metrics[]? | select(.resource.name==\"cpu\" and .resource.target.averageUtilization==50)] | length > 0"' _ "$H"
  check 1 "minReplicas 1" sh -c 'echo "$1" | jq -e "(.spec.minReplicas // 1)==1"' _ "$H"
  check 1 "maxReplicas 4" sh -c 'echo "$1" | jq -e ".spec.maxReplicas==4"' _ "$H"
  check 2 "scale-down stabilization window 30s" sh -c 'echo "$1" | jq -e ".spec.behavior.scaleDown.stabilizationWindowSeconds==30"' _ "$H"
}

q6() {
  check 2 "/root/resources.yaml lists every cert-manager CRD" sh -c '
    [ -s /root/resources.yaml ] || exit 1
    names=$(kubectl get crd -o name | sed "s|.*/||" | grep "cert-manager.io\$"); [ -n "$names" ] || exit 1
    for n in $names; do grep -q "$n" /root/resources.yaml || exit 1; done'
  check 2 "/root/subject.yaml documents Certificate spec.subject" sh -c '
    grep -q organizations /root/subject.yaml && grep -q serialNumber /root/subject.yaml && grep -qi subject /root/subject.yaml'
}

q7() {
  local want P; want=$(cat /opt/.scenario/q7-want 2>/dev/null || echo 999)
  P=$(kc get priorityclass high-priority -o json 2>/dev/null)
  check 2 "PriorityClass high-priority value is $want (one below the highest user-defined class)" sh -c 'echo "$1" | jq -e ".value==$2"' _ "$P" "$want"
  check 1 "high-priority is not the global default" sh -c 'echo "$1" | jq -e "(.globalDefault // false)==false"' _ "$P"
  check 1 "busybox-logger uses priorityClassName high-priority" eq \
    "$(kc -n priority get deploy busybox-logger -o jsonpath='{.spec.template.spec.priorityClassName}')" high-priority
  waitfor "$WAIT" sh -c "kubectl -n priority get pods -l app=busybox-logger --field-selector=status.phase=Running -o jsonpath='{.items[*].spec.priority}' | grep -qw $want"
  check 1 "a running busybox-logger pod has priority $want" sh -c \
    "kubectl -n priority get pods -l app=busybox-logger --field-selector=status.phase=Running -o jsonpath='{.items[*].spec.priority}' | grep -qw $want"
}

q8() {
  check 1 "cri-dockerd package installed with dpkg (node01)" on_node01 'dpkg -l cri-dockerd 2>/dev/null | grep -q "^ii"'
  check 1 "cri-docker.service enabled (node01)" on_node01 'systemctl is-enabled cri-docker.service 2>/dev/null | grep -qx enabled'
  check 1 "cri-docker.service active (node01)" on_node01 'systemctl is-active --quiet cri-docker.service'
  check 1 "net.bridge.bridge-nf-call-iptables = 1" on_node01 '[ "$(sysctl -n net.bridge.bridge-nf-call-iptables)" = 1 ]'
  check 1 "net.ipv6.conf.all.forwarding = 1" on_node01 '[ "$(sysctl -n net.ipv6.conf.all.forwarding)" = 1 ]'
  check 1 "net.ipv4.ip_forward = 1" on_node01 '[ "$(sysctl -n net.ipv4.ip_forward)" = 1 ]'
  check 1 "net.netfilter.nf_conntrack_max = 131072" on_node01 '[ "$(sysctl -n net.netfilter.nf_conntrack_max)" = 131072 ]'
  check 1 "all four settings persisted under /etc/sysctl.d or /etc/sysctl.conf" on_node01 '
    for k in net.bridge.bridge-nf-call-iptables net.ipv6.conf.all.forwarding net.ipv4.ip_forward net.netfilter.nf_conntrack_max; do
      cat /etc/sysctl.conf /etc/sysctl.d/*.conf 2>/dev/null | grep -Eq "^[[:space:]]*$k[[:space:]]*=" || exit 1
    done'
}

q9() {
  local P; P=$(kc -n default get pod permission-pod -o json 2>/dev/null)
  check 2 "node01 tainted PERMISSION=granted:NoSchedule" has \
    "$(kc get node node01 -o jsonpath='{range .spec.taints[*]}{.key}={.value}:{.effect} {end}')" "PERMISSION=granted:NoSchedule"
  check 1 "pod permission-pod tolerates PERMISSION=granted:NoSchedule" sh -c '
    echo "$1" | jq -e "[.spec.tolerations[]? | select(.key==\"PERMISSION\" and (.effect==\"NoSchedule\" or .effect==null) and
      ((.operator==\"Exists\") or (.value==\"granted\")))] | length > 0"' _ "$P"
  waitfor "$WAIT" sh -c 'kubectl -n default get pod permission-pod -o jsonpath="{.status.phase}" | grep -qx Running'
  check 2 "permission-pod is Running on node01" sh -c '
    [ "$(kubectl -n default get pod permission-pod -o jsonpath="{.status.phase}/{.spec.nodeName}")" = "Running/node01" ]'
}

q10() {
  local G R; G=$(kc -n default get gateway web-gateway -o json 2>/dev/null); R=$(kc -n default get httproute web-route -o json 2>/dev/null)
  local L='[.spec.listeners[]? | select(.protocol=="HTTPS" and .port==443)]'
  check 1 "Gateway web-gateway uses GatewayClass nginx-class" sh -c 'echo "$1" | jq -e ".spec.gatewayClassName==\"nginx-class\""' _ "$G"
  check 1 "an HTTPS listener on port 443" sh -c "echo \"\$1\" | jq -e '$L | length > 0'" _ "$G"
  check 1 "listener hostname gateway.web.k8s.local" sh -c "echo \"\$1\" | jq -e '$L | map(select(.hostname==\"gateway.web.k8s.local\")) | length > 0'" _ "$G"
  check 1 "listener terminates TLS with Secret web-tls" sh -c "echo \"\$1\" | jq -e '$L | map(select((.tls.mode // \"Terminate\")==\"Terminate\" and ([.tls.certificateRefs[]?.name] | index(\"web-tls\")))) | length > 0'" _ "$G"
  check 1 "HTTPRoute web-route: parent web-gateway, hostname gateway.web.k8s.local" sh -c '
    echo "$1" | jq -e "([.spec.parentRefs[]?.name] | index(\"web-gateway\")) and ([.spec.hostnames[]?] | index(\"gateway.web.k8s.local\"))"' _ "$R"
  check 1 "route matches path prefix /" sh -c '
    echo "$1" | jq -e "[.spec.rules[]? | (.matches // [{}])[] | select(((.path.type // \"PathPrefix\")==\"PathPrefix\") and ((.path.value // \"/\")==\"/\"))] | length > 0"' _ "$R"
  check 1 "route sends traffic to web-service:80" sh -c '
    echo "$1" | jq -e "[.spec.rules[]?.backendRefs[]? | select(.name==\"web-service\" and .port==80)] | length > 0"' _ "$R"
}

q11() {
  local S I NP IP; S=$(kc -n echo-sound get svc echo-service -o json 2>/dev/null); I=$(kc -n echo-sound get ingress echo -o json 2>/dev/null)
  check 1 "Service echo-sound/echo-service is type NodePort" sh -c 'echo "$1" | jq -e ".spec.type==\"NodePort\""' _ "$S"
  check 1 "service port 8080 -> pods' 8080, with endpoints" sh -c '
    echo "$1" | jq -e "[.spec.ports[] | select(.port==8080 and ((.targetPort // 8080)==8080))] | length > 0" &&
    [ -n "$(kubectl -n echo-sound get endpoints echo-service -o jsonpath="{.subsets[*].addresses[*].ip}")" ]' _ "$S"
  check 1 "Ingress echo-sound/echo for host example.org" sh -c 'echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"example.org\")] | length > 0"' _ "$I"
  check 1 "path /echo -> echo-service:8080" sh -c '
    echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"example.org\") | .http.paths[]? |
      select(.path==\"/echo\" and .backend.service.name==\"echo-service\" and .backend.service.port.number==8080)] | length > 0"' _ "$I"
  NP=$(echo "$S" | jq -r '.spec.ports[0].nodePort // empty' 2>/dev/null); IP=$(node_ip)
  check 2 "curl NODEIP:NODEPORT/echo returns 200" eq "$(http_code "http://$IP:${NP:-0}/echo")" 200
}

q12() {
  local Z; Z=$(kc -n backend get netpol policy-z -o json 2>/dev/null)
  check 3 "policy-z (frontend namespace + app=frontend, TCP 80) deployed in backend" sh -c '
    echo "$1" | jq -e ".spec.podSelector.matchLabels.app==\"backend\" and (.spec.ingress[0].from|length)==2 and .spec.ingress[0].ports[0].port==80"' _ "$Z"
  check 1 "the wider policies (policy-x, policy-y) are not deployed" sh -c '
    ! kubectl -n backend get netpol policy-x >/dev/null 2>&1 && ! kubectl -n backend get netpol policy-y >/dev/null 2>&1'
}

q13() {
  local SC; SC=$(kc get sc local-storage -o json 2>/dev/null)
  check 1 "StorageClass local-storage uses rancher.io/local-path" sh -c 'echo "$1" | jq -e ".provisioner==\"rancher.io/local-path\""' _ "$SC"
  check 1 "volumeBindingMode WaitForFirstConsumer" sh -c 'echo "$1" | jq -e ".volumeBindingMode==\"WaitForFirstConsumer\""' _ "$SC"
  check 1 "local-storage is the default class" sh -c 'echo "$1" | jq -e ".metadata.annotations[\"storageclass.kubernetes.io/is-default-class\"]==\"true\""' _ "$SC"
  check 1 "it is the only default class" sh -c '
    [ "$(kubectl get sc -o json | jq "[.items[] | select(.metadata.annotations[\"storageclass.kubernetes.io/is-default-class\"]==\"true\")] | length")" = 1 ]'
  check 1 "StorageClass standard still exists (not deleted)" kc get sc standard
}

q14() {
  local D S IP; D=$(kc -n relative get deploy nodeport-deployment -o json 2>/dev/null); S=$(kc -n relative get svc nodeport-service -o json 2>/dev/null)
  check 1 "deployment declares containerPort 80, name http, TCP" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[0].ports[]? | select(.containerPort==80 and .name==\"http\" and ((.protocol // \"TCP\")==\"TCP\"))] | length > 0"' _ "$D"
  check 1 "Service relative/nodeport-service is type NodePort" sh -c 'echo "$1" | jq -e ".spec.type==\"NodePort\""' _ "$S"
  check 1 "service port 80 -> container port 80 (or http), TCP" sh -c '
    echo "$1" | jq -e "[.spec.ports[] | select(.port==80 and ((.targetPort // 80)==80 or .targetPort==\"http\") and ((.protocol // \"TCP\")==\"TCP\"))] | length > 0"' _ "$S"
  check 1 "nodePort 30080" sh -c 'echo "$1" | jq -e "[.spec.ports[] | select(.nodePort==30080)] | length > 0"' _ "$S"
  check 1 "service selects both deployment pods" sh -c '
    [ "$(kubectl -n relative get endpoints nodeport-service -o jsonpath="{.subsets[*].addresses[*].ip}" | wc -w)" -ge 2 ]'
  IP=$(node_ip)
  check 1 "curl NODEIP:30080 returns 200" eq "$(http_code "http://$IP:30080/")" 200
}

q15() {
  local CM IP; CM=$(kc -n nginx-static get cm nginx-config -o jsonpath='{.data.nginx\.conf}' 2>/dev/null)
  IP=$(kc -n nginx-static get svc nginx-static -o jsonpath='{.spec.clusterIP}' 2>/dev/null)
  check 2 "ConfigMap nginx-config allows TLSv1.3 only" sh -c '
    echo "$1" | grep -Eq "^[[:space:]]*ssl_protocols[[:space:]]+TLSv1\.3[[:space:]]*;" && ! echo "$1" | grep -q "TLSv1\.2"' _ "$CM"
  check 1 "/etc/hosts maps the service IP to ckaquestion.k8s.local" sh -c '
    [ -n "$1" ] && grep -Eq "^[[:space:]]*$1[[:space:]]+(.*[[:space:]])?ckaquestion\.k8s\.local([[:space:]]|\$)" /etc/hosts' _ "$IP"
  waitfor "$WAIT" curl -sk --tlsv1.3 -m 5 --resolve "ckaquestion.k8s.local:443:$IP" https://ckaquestion.k8s.local
  check 2 "live: TLS 1.2 handshake refused while TLS 1.3 works (pod picked up the new config)" sh -c '
    curl -sk --tlsv1.3 -m 5 --resolve "ckaquestion.k8s.local:443:$1" https://ckaquestion.k8s.local >/dev/null &&
    ! curl -sk --tls-max 1.2 -m 5 --resolve "ckaquestion.k8s.local:443:$1" https://ckaquestion.k8s.local >/dev/null' _ "$IP"
  check 2 "curl -k --tlsv1.3 https://ckaquestion.k8s.local works by name" curl -sk --tlsv1.3 -m 5 https://ckaquestion.k8s.local
}

q16() {
  local D; D=$(kc -n patch-ns get deploy resource-app -o json 2>/dev/null)
  local R='.spec.template.spec.containers[] | select(.name=="nginx") | .resources'
  check 1 "nginx CPU limit 500m" sh -c "echo \"\$1\" | jq -e '($R).limits.cpu==\"500m\"'" _ "$D"
  check 1 "nginx memory limit 512Mi" sh -c "echo \"\$1\" | jq -e '($R).limits.memory==\"512Mi\"'" _ "$D"
  check 1 "requests unchanged (100m / 128Mi)" sh -c "echo \"\$1\" | jq -e '($R).requests.cpu==\"100m\" and ($R).requests.memory==\"128Mi\"'" _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n patch-ns get deploy resource-app -o json | jq -e ".status.updatedReplicas==2 and .status.availableReplicas==2 and .status.replicas==2"'
  check 1 "2 replicas available, all on the new spec" sh -c '
    kubectl -n patch-ns get deploy resource-app -o json | jq -e ".spec.replicas==2 and .status.updatedReplicas==2 and .status.availableReplicas==2 and .status.replicas==2"'
  check 1 "limits were changed with kubectl patch (field manager kubectl-patch)" sh -c '
    echo "$1" | jq -e "[.metadata.managedFields[]? | select(.manager==\"kubectl-patch\") | .fieldsV1 | tostring | select(test(\"f:limits\"))] | length > 0"' _ "$D"
}

q17() {
  if [ ! -f /opt/.broke ]; then note "not attempted: /opt/break.sh was never run"; MAX=10; return; fi
  waitfor "$WAIT" kubectl get --raw=/readyz
  api_check
  local want; want=$(grep -oP '(?<=--etcd-servers=)\S+' /opt/.scenario/kube-apiserver.yaml.orig 2>/dev/null)
  check 2 "kube-apiserver points at the etcd client port again" sh -c \
    'grep -q -- "--etcd-servers=$1\$" /etc/kubernetes/manifests/kube-apiserver.yaml || grep -q -- "--etcd-servers=$1 " /etc/kubernetes/manifests/kube-apiserver.yaml' _ "$want"
  check 3 "API server answers /readyz" kc get --raw=/readyz
  check 1 "kubectl get nodes works" kc get nodes
  check 1 "kubectl get pods -A works" kc get pods -A
  check 2 "every node Ready" sh -c 'out=$(kubectl get nodes --no-headers) && [ -n "$out" ] && ! echo "$out" | grep -qv " Ready"'
  check 1 "control-plane static pods all Running" sh -c '
    p=$(kubectl -n kube-system get pods -l tier=control-plane --no-headers) && [ -n "$p" ] &&
    ! echo "$p" | awk "{print \$3}" | grep -qv Running'
}

# CKA-style grader engine (shared). Each mock exam's grader.sh defines EXAM_* settings and q1..qN.
# sync.py concatenates this file + the exam's grader.sh and embeds it in background.sh, which
# installs it at /opt/.exam/grade.sh.
#
#   grade.sh record <n>   step Check: grade question n silently, store the result, reveal nothing
#   grade.sh report       end of exam: re-grade every question against final cluster state
#
# Like the real exam: partial credit per requirement, results hidden until you submit, final
# state is what counts. Because this cluster is shared (the real exam gives each question its own
# cluster), if the API server is down at submit time, API-dependent questions fall back to the
# score recorded at their last Check.
export KUBECONFIG=/root/.kube/config
DIR=/opt/.exam
mkdir -p "$DIR/results"
WAIT=${WAIT:-6}          # seconds to let things settle per wait (x2)
API_UP=1

kc() { [ "$API_UP" = 1 ] || return 1; kubectl --request-timeout=8s "$@"; }
eq()  { [ "$1" = "$2" ]; }
has() { case "$1" in *"$2"*) return 0 ;; *) return 1 ;; esac; }
ge()  { [ "${1:-0}" -ge "$2" ] 2>/dev/null; }
waitfor() { local n=$1; shift; for _ in $(seq 1 "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
on_node01() { ssh -o StrictHostKeyChecking=no -o ConnectTimeout=8 -o BatchMode=yes node01 "$@"; }

GOT=0; MAX=0; LINES=""
check() { # check <points> "<requirement>" <command...>
  local pts=$1 label=$2; shift 2
  MAX=$((MAX + pts))
  if "$@" >/dev/null 2>&1; then
    GOT=$((GOT + pts)); LINES+=$(printf '    %-7s %s' "+$pts" "$label")$'\n'
  else
    LINES+=$(printf '    %-7s %s' "0/$pts" "$label")$'\n'
  fi
}
note() { LINES+="    note:   $*"$'\n'; }

grade_q() { # grade_q <n>  -> writes $DIR/results/q<n>.{score,max,detail}
  local n=$1
  GOT=0; MAX=0; LINES=""
  "q$n"
  echo "$GOT" > "$DIR/results/q$n.score"
  echo "$MAX" > "$DIR/results/q$n.max"
  printf '%s' "$LINES" > "$DIR/results/q$n.detail"
}

api_check() {
  kubectl --request-timeout=5s get --raw=/readyz >/dev/null 2>&1 && API_UP=1 || API_UP=0
}

case "$1" in
  record)
    command -v jq >/dev/null || { echo "jq missing: apt-get install -y jq"; exit 0; }
    api_check
    n=$2
    if [ "$API_UP" = 0 ] && [ "$n" != "$EXAM_TROUBLESHOOT_Q" ]; then
      echo "The API server is not answering, so Q$n cannot be recorded right now."
      echo "Your previously recorded answer (if any) is kept. Move on and come back."
      exit 0
    fi
    WAIT=3 grade_q "$n"
    date +%s > "$DIR/results/q$n.at"
    echo "Answer for Q$n recorded. Like the real exam, scores are revealed only when you submit."
    echo "You can change your answer and press Check again any time before submitting."
    ;;
  report)
    command -v jq >/dev/null || { echo "jq missing: apt-get install -y jq"; exit 0; }
    api_check
    TOTAL=0; MAXT=0; OUT=""
    for n in $(seq 1 "$EXAM_QUESTIONS"); do
      title_var="EXAM_Q${n}_TITLE"; pts_var="EXAM_Q${n}_POINTS"
      cp "$DIR/results/q$n.score" "$DIR/results/q$n.recorded" 2>/dev/null
      grade_q "$n"
      s=$GOT; m=$MAX; src="final cluster state"
      if [ "$API_UP" = 0 ] && [ "$n" != "$EXAM_TROUBLESHOOT_Q" ]; then
        if [ -f "$DIR/results/q$n.recorded" ]; then
          s=$(cat "$DIR/results/q$n.recorded"); src="recorded at your last Check (API server down at submit)"
        else
          src="API server down at submit and never checked"
        fi
      fi
      TOTAL=$((TOTAL + s)); MAXT=$((MAXT + m))
      OUT+=$(printf '\nQ%-3s %-40s %2s / %-2s  (%s)' "$n" "${!title_var}" "$s" "$m" "$src")$'\n'
      OUT+="$(cat "$DIR/results/q$n.detail")"$'\n'
    done
    PCT=$(( MAXT > 0 ? TOTAL * 100 / MAXT : 0 ))
    S=$(cat /opt/.exam-start 2>/dev/null || date +%s)
    USED=$(( ($(date +%s) - S) / 60 )); LIMIT=$(cat /opt/.exam-length 2>/dev/null || echo "?")
    {
      echo "================ $EXAM_NAME — score report ================"
      [ "$API_UP" = 0 ] && echo "WARNING: the API server was unreachable at submit time."
      printf '%s' "$OUT"
      echo
      echo "-------------------------------------------------------------"
      printf 'Score: %s / %s  (%s%%)   Pass mark: %s%%   Time used: %s of %s min\n' \
        "$TOTAL" "$MAXT" "$PCT" "$EXAM_PASS_PCT" "$USED" "$LIMIT"
      if [ "$PCT" -ge "$EXAM_PASS_PCT" ]; then echo "Result: PASS"; else echo "Result: FAIL"; fi
      [ "$LIMIT" != "?" ] && [ "$USED" -gt "$LIMIT" ] && \
        echo "You went over time. In the real exam, work after the deadline is not scored."
      echo "Worked solutions with explanations are on the final page."
    } | tee "$DIR/report.txt"
    ;;
  *) echo "usage: grade.sh record <n> | report"; exit 0 ;;
esac
exit 0
GRADEREOF
chmod 700 /opt/.exam/grade.sh
printf '#!/bin/bash\nbash /opt/.exam/grade.sh report\n' > /usr/local/bin/exam-submit
chmod +x /usr/local/bin/exam-submit
# ---- end grader ----
