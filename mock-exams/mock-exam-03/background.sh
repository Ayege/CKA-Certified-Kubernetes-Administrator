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

# Q5 needs podman (install in the background of setup; it is the slowest part)
command -v podman >/dev/null 2>&1 || retry 3 sh -c 'DEBIAN_FRONTEND=noninteractive apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq podman'
mkdir -p /root/app-source
cat > /root/app-source/Dockerfile <<'EOF'
FROM docker.io/library/busybox:1.36
COPY index.html /www/index.html
CMD ["httpd", "-f", "-p", "8080", "-h", "/www"]
EOF
echo "my-app 1.0" > /root/app-source/index.html

for n in $(seq 1 16); do kubectl create ns q$n >/dev/null 2>&1; done

cat > /opt/.scenario/seed.yaml <<'EOF'
# ---------- Q1: hard-coded credentials ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: api-server, namespace: q1}
spec:
  replicas: 1
  selector: {matchLabels: {app: api-server}}
  template:
    metadata: {labels: {app: api-server}}
    spec:
      containers:
      - name: server
        image: nginx:1.27-alpine
        env:
        - {name: DB_USER, value: "admin"}
        - {name: DB_PASS, value: "Secret123!"}
---
# ---------- Q3: pod failing with authorization errors ----------
apiVersion: v1
kind: Pod
metadata: {name: log-collector, namespace: q3}
spec:
  containers:
  - name: collector
    image: busybox:1.36
    command: ["/bin/sh", "-c"]
    args:
    - while true; do echo 'Error from server (Forbidden): pods is forbidden: User "system:serviceaccount:q3:default" cannot list resource "pods" in API group "" in the namespace "q3"'; sleep 5; done
---
# ---------- Q4: several SAs / Roles / RoleBindings ----------
apiVersion: v1
kind: ServiceAccount
metadata: {name: monitor-sa, namespace: q4}
---
apiVersion: v1
kind: ServiceAccount
metadata: {name: wrong-sa, namespace: q4}
---
apiVersion: v1
kind: ServiceAccount
metadata: {name: admin-sa, namespace: q4}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: metrics-reader, namespace: q4}
rules:
- {apiGroups: [""], resources: ["pods", "services"], verbs: ["get", "list"]}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: full-access, namespace: q4}
rules:
- {apiGroups: ["*"], resources: ["*"], verbs: ["*"]}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: view-only, namespace: q4}
rules:
- {apiGroups: [""], resources: ["pods"], verbs: ["get"]}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: monitor-binding, namespace: q4}
subjects: [{kind: ServiceAccount, name: monitor-sa, namespace: q4}]
roleRef: {kind: Role, name: metrics-reader, apiGroup: rbac.authorization.k8s.io}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: admin-binding, namespace: q4}
subjects: [{kind: ServiceAccount, name: admin-sa, namespace: q4}]
roleRef: {kind: Role, name: full-access, apiGroup: rbac.authorization.k8s.io}
---
apiVersion: v1
kind: Pod
metadata: {name: metrics-pod, namespace: q4}
spec:
  serviceAccountName: wrong-sa
  containers:
  - name: metrics-collector
    image: busybox:1.36
    command: ["/bin/sh", "-c"]
    args: ["while true; do echo 'Error: pods is forbidden: cannot list pods or services in namespace q4'; sleep 5; done"]
---
# ---------- Q6: stable deployment + service ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: web-app, namespace: q6}
spec:
  replicas: 5
  selector: {matchLabels: {app: webapp, version: v1}}
  template:
    metadata: {labels: {app: webapp, version: v1}}
    spec:
      containers:
      - {name: nginx, image: "nginx:1.27-alpine"}
---
apiVersion: v1
kind: Service
metadata: {name: web-service, namespace: q6}
spec:
  selector: {app: webapp}
  ports: [{port: 80, targetPort: 80}]
---
# ---------- Q7: policies are right, labels are wrong ----------
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: deny-all, namespace: q7}
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-frontend-to-backend, namespace: q7}
spec:
  podSelector: {matchLabels: {role: backend}}
  policyTypes: [Ingress]
  ingress:
  - from: [{podSelector: {matchLabels: {role: frontend}}}]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-backend-to-db, namespace: q7}
spec:
  podSelector: {matchLabels: {role: db}}
  policyTypes: [Ingress]
  ingress:
  - from: [{podSelector: {matchLabels: {role: backend}}}]
---
apiVersion: v1
kind: Pod
metadata: {name: frontend, namespace: q7, labels: {role: wrong-frontend}}
spec:
  containers: [{name: web, image: "nginx:1.27-alpine"}]
---
apiVersion: v1
kind: Pod
metadata: {name: backend, namespace: q7, labels: {role: wrong-backend}}
spec:
  containers: [{name: app, image: "nginx:1.27-alpine"}]
---
apiVersion: v1
kind: Pod
metadata: {name: database, namespace: q7, labels: {role: wrong-db}}
spec:
  containers: [{name: db, image: "redis:7-alpine"}]
---
# ---------- Q9: deployment to update and roll back ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: app-v1, namespace: q9}
spec:
  replicas: 3
  selector: {matchLabels: {app: app-v1}}
  template:
    metadata: {labels: {app: app-v1}}
    spec:
      containers: [{name: nginx, image: "nginx:1.20"}]
---
# ---------- Q10: API on 8080 that serves /ready ----------
apiVersion: v1
kind: ConfigMap
metadata: {name: api-conf, namespace: q10}
data:
  default.conf: |
    server {
      listen 8080;
      location /ready { return 200 "ready\n"; }
      location /      { return 200 "api\n"; }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: api-deploy, namespace: q10}
spec:
  replicas: 2
  selector: {matchLabels: {app: api}}
  template:
    metadata: {labels: {app: api}}
    spec:
      containers:
      - name: api
        image: nginxinc/nginx-unprivileged:1.27-alpine
        ports: [{containerPort: 8080}]
        volumeMounts: [{name: conf, mountPath: /etc/nginx/conf.d}]
      volumes:
      - name: conf
        configMap: {name: api-conf}
---
# ---------- Q11: no security context yet ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: secure-app, namespace: q11}
spec:
  replicas: 1
  selector: {matchLabels: {app: secure-app}}
  template:
    metadata: {labels: {app: secure-app}}
    spec:
      containers:
      - {name: app, image: "busybox:1.36", command: ["sleep", "infinity"]}
---
# ---------- Q12: service with the wrong selector ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: web-app, namespace: q12}
spec:
  replicas: 2
  selector: {matchLabels: {app: webapp, tier: frontend}}
  template:
    metadata: {labels: {app: webapp, tier: frontend}}
    spec:
      containers: [{name: nginx, image: "nginx:1.27-alpine"}]
---
apiVersion: v1
kind: Service
metadata: {name: web-svc, namespace: q12}
spec:
  selector: {app: wrongapp}
  ports: [{port: 80, targetPort: 80}]
---
# ---------- Q13: app on 9090 ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: api-server, namespace: q13}
spec:
  replicas: 2
  selector: {matchLabels: {app: api}}
  template:
    metadata: {labels: {app: api}}
    spec:
      containers:
      - name: api
        image: busybox:1.36
        command: ["sh", "-c", "mkdir -p /www && echo api > /www/index.html && httpd -f -p 9090 -h /www"]
        ports: [{containerPort: 9090}]
---
# ---------- Q14: web app behind a service on 8080 ----------
apiVersion: apps/v1
kind: Deployment
metadata: {name: web-deploy, namespace: q14}
spec:
  replicas: 2
  selector: {matchLabels: {app: web}}
  template:
    metadata: {labels: {app: web}}
    spec:
      containers:
      - name: web
        image: nginxinc/nginx-unprivileged:1.27-alpine
        ports: [{containerPort: 8080}]
---
apiVersion: v1
kind: Service
metadata: {name: web-svc, namespace: q14}
spec:
  selector: {app: web}
  ports: [{port: 8080, targetPort: 8080}]
---
# ---------- Q15: backend for the ingress to fix ----------
apiVersion: v1
kind: Service
metadata: {name: api-svc, namespace: q15}
spec:
  selector: {app: api}
  ports: [{port: 8080, targetPort: 8080}]
---
# ---------- Q16: quota ----------
apiVersion: v1
kind: ResourceQuota
metadata: {name: compute-quota, namespace: q16}
spec:
  hard:
    requests.cpu: "2"
    requests.memory: 4Gi
    limits.cpu: "4"
    limits.memory: 8Gi
    pods: "10"
EOF
retry 5 kubectl apply -f /opt/.scenario/seed.yaml

# Q7: remember the policies so the grader can tell if they were edited
kubectl -n q7 get netpol -o json | jq -S '[.items[] | {name: .metadata.name, spec: .spec}] | sort_by(.name)' | md5sum | cut -d' ' -f1 > /opt/.scenario/q7-netpol.md5

# Q8: a manifest that will not apply
cat > /root/broken-deploy.yaml <<'EOF'
apiVersion: extensions/v1beta1
kind: Deployment
metadata:
  name: broken-deploy
  namespace: q8
spec:
  replicas: 2
  template:
    metadata:
      labels:
        app: broken-app
    spec:
      containers:
      - name: nginx
        image: nginx:1.27-alpine
EOF

# Q15: an ingress with an invalid pathType
cat > /root/fix-ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: api-ingress
  namespace: q15
spec:
  rules:
  - http:
      paths:
      - path: /api
        pathType: InvalidType
        backend:
          service:
            name: api-svc
            port:
              number: 8080
EOF

for ns in q1 q3 q4 q6 q7 q9 q10 q11 q12 q13 q14; do wait_pods $ns; done
# ---- grader (generated by tools/sync.py) ----
mkdir -p /opt/.exam/results
cat > /opt/.exam/grade.sh <<'GRADEREOF'
#!/bin/bash
# Mock Exam 03 (CKAD-style) grading rubric. 16 questions, 100 points.
# Questions adapted from github.com/aravind4799/CKAD-Practice-Questions.
# Embedded into background.sh by tools/sync.py — edit here, then run sync.
EXAM_NAME="Mock Exam 03 (CKAD-style)"
EXAM_QUESTIONS=16
EXAM_PASS_PCT=66
EXAM_TROUBLESHOOT_Q=0
EXAM_Q1_TITLE="Secret from hard-coded env";   EXAM_Q1_POINTS=8
EXAM_Q2_TITLE="CronJob with history limits";  EXAM_Q2_POINTS=6
EXAM_Q3_TITLE="SA + Role + RoleBinding";      EXAM_Q3_POINTS=9
EXAM_Q4_TITLE="Pick the right ServiceAccount"; EXAM_Q4_POINTS=5
EXAM_Q5_TITLE="Build & save image (podman)";  EXAM_Q5_POINTS=7
EXAM_Q6_TITLE="Canary deployment";            EXAM_Q6_POINTS=8
EXAM_Q7_TITLE="NetworkPolicy via pod labels"; EXAM_Q7_POINTS=6
EXAM_Q8_TITLE="Fix broken Deployment YAML";   EXAM_Q8_POINTS=6
EXAM_Q9_TITLE="Rolling update & rollback";    EXAM_Q9_POINTS=5
EXAM_Q10_TITLE="Readiness probe";             EXAM_Q10_POINTS=7
EXAM_Q11_TITLE="Security context";            EXAM_Q11_POINTS=5
EXAM_Q12_TITLE="Fix Service selector";        EXAM_Q12_POINTS=4
EXAM_Q13_TITLE="NodePort Service";            EXAM_Q13_POINTS=5
EXAM_Q14_TITLE="Ingress";                     EXAM_Q14_POINTS=7
EXAM_Q15_TITLE="Fix Ingress pathType";        EXAM_Q15_POINTS=5
EXAM_Q16_TITLE="Requests/limits under quota"; EXAM_Q16_POINTS=7

# jq helpers: CPU -> millicores, memory -> MiB
JQ_UNITS='def cpu: tostring | if test("m$") then rtrimstr("m")|tonumber else tonumber*1000 end;
def mem: tostring | if test("Gi$") then rtrimstr("Gi")|tonumber*1024 elif test("Mi$") then rtrimstr("Mi")|tonumber
  elif test("G$") then rtrimstr("G")|tonumber*1000*1000*1000/1048576 elif test("M$") then rtrimstr("M")|tonumber*1000*1000/1048576
  elif test("Ki$") then rtrimstr("Ki")|tonumber/1024 else tonumber/1048576 end;'

jqe() { printf '%s' "$1" | jq -e "$2" >/dev/null; }  # jqe <json> <filter>

avail_all() { # avail_all <ns> <deploy> — rollout finished and all replicas available
  kc -n "$1" get deploy "$2" -o json | jq -e '.status.observedGeneration >= .metadata.generation and
    (.status.updatedReplicas // 0) == .spec.replicas and (.status.availableReplicas // 0) == .spec.replicas and
    ((.status.unavailableReplicas // 0) == 0)'
}

q1() {
  local D; D=$(kc -n q1 get deploy api-server -o json 2>/dev/null)
  check 2 "Secret q1/db-credentials has DB_USER=admin and DB_PASS=Secret123!" sh -c '[ "$1" = admin ] && [ "$2" = "Secret123!" ]' _ \
    "$(kc -n q1 get secret db-credentials -o jsonpath='{.data.DB_USER}' | base64 -d 2>/dev/null)" \
    "$(kc -n q1 get secret db-credentials -o jsonpath='{.data.DB_PASS}' | base64 -d 2>/dev/null)"
  check 2 "DB_USER comes from secretKeyRef db-credentials" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[].env[]? | select(.name==\"DB_USER\") | .valueFrom.secretKeyRef.name] | index(\"db-credentials\")"' _ "$D"
  check 2 "DB_PASS comes from secretKeyRef db-credentials" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[].env[]? | select(.name==\"DB_PASS\") | .valueFrom.secretKeyRef.name] | index(\"db-credentials\")"' _ "$D"
  check 1 "no plain-text value left for DB_USER or DB_PASS" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[].env[]? | select((.name==\"DB_USER\" or .name==\"DB_PASS\") and .value != null)] | length == 0"' _ "$D"
  waitfor "$WAIT" avail_all q1 api-server
  check 1 "Deployment q1/api-server rolled out and available" avail_all q1 api-server
}

q2() {
  local C; C=$(kc -n q2 get cronjob backup-job -o json 2>/dev/null)
  check 1 "CronJob q2/backup-job, schedule */30 * * * *" sh -c 'echo "$1" | jq -e ".spec.schedule==\"*/30 * * * *\""' _ "$C"
  check 1 "busybox image, command echoes \"Backup completed\"" sh -c '
    echo "$1" | jq -e ".spec.jobTemplate.spec.template.spec.containers[0] | (.image|test(\"busybox\")) and (((.command // []) + (.args // [])) | join(\" \") | test(\"Backup completed\"))"' _ "$C"
  check 1 "successfulJobsHistoryLimit: 3" sh -c 'echo "$1" | jq -e ".spec.successfulJobsHistoryLimit==3"' _ "$C"
  check 1 "failedJobsHistoryLimit: 2" sh -c 'echo "$1" | jq -e ".spec.failedJobsHistoryLimit==2"' _ "$C"
  check 1 "activeDeadlineSeconds: 300 on the Job spec" sh -c 'echo "$1" | jq -e ".spec.jobTemplate.spec.activeDeadlineSeconds==300"' _ "$C"
  check 1 "restartPolicy: Never" sh -c 'echo "$1" | jq -e ".spec.jobTemplate.spec.template.spec.restartPolicy==\"Never\""' _ "$C"
}

q3() {
  local AS="--as=system:serviceaccount:q3:log-sa"
  check 1 "ServiceAccount q3/log-sa exists" kc -n q3 get sa log-sa
  check 2 "Role q3/log-role grants get, list, watch on pods" sh -c '
    echo "$1" | jq -e "[.rules[] | select((.resources|index(\"pods\")) and (.verbs|index(\"get\")) and (.verbs|index(\"list\")) and (.verbs|index(\"watch\")))] | length > 0"' _ "$(kc -n q3 get role log-role -o json)"
  check 2 "RoleBinding q3/log-rb binds Role log-role to log-sa" sh -c '
    echo "$1" | jq -e ".roleRef.kind==\"Role\" and .roleRef.name==\"log-role\" and ([.subjects[]? | select(.kind==\"ServiceAccount\" and .name==\"log-sa\")] | length > 0)"' _ "$(kc -n q3 get rolebinding log-rb -o json)"
  check 2 "Pod q3/log-collector runs as log-sa and is Running" sh -c '
    echo "$1" | jq -e ".spec.serviceAccountName==\"log-sa\" and .status.phase==\"Running\""' _ "$(kc -n q3 get pod log-collector -o json)"
  check 1 "log-sa can list pods in q3" eq "$(kc auth can-i list pods -n q3 $AS)" yes
  check 1 "log-sa cannot delete pods (no over-granting)" eq "$(kc auth can-i delete pods -n q3 $AS)" no
}

q4() {
  local P; P=$(kc -n q4 get pod metrics-pod -o json 2>/dev/null)
  check 3 "metrics-pod uses monitor-sa (bound to metrics-reader)" sh -c 'echo "$1" | jq -e ".spec.serviceAccountName==\"monitor-sa\""' _ "$P"
  check 1 "metrics-pod is Running" sh -c 'echo "$1" | jq -e ".status.phase==\"Running\""' _ "$P"
  check 1 "existing Roles and RoleBindings left unchanged" sh -c '
    [ "$(kubectl -n q4 get rolebinding monitor-binding -o jsonpath="{.subjects[0].name}/{.roleRef.name}")" = monitor-sa/metrics-reader ] &&
    [ "$(kubectl -n q4 get rolebinding admin-binding -o jsonpath="{.subjects[0].name}/{.roleRef.name}")" = admin-sa/full-access ] &&
    [ -z "$(kubectl -n q4 get rolebinding -o name | grep -v -e monitor-binding -e admin-binding)" ]'
}

q5() {
  check 2 "image my-app:1.0 exists in podman's local store" sh -c 'podman images --format "{{.Repository}}:{{.Tag}}" | grep -Eq "(^|/)my-app:1\.0$"'
  check 2 "/root/my-app.tar exists" test -s /root/my-app.tar
  check 3 "the tarball is an image archive containing my-app:1.0" sh -c '
    tar -tf /root/my-app.tar 2>/dev/null | grep -Eq "^(manifest\.json|index\.json)$" &&
    { tar -xOf /root/my-app.tar manifest.json 2>/dev/null; tar -xOf /root/my-app.tar index.json 2>/dev/null; tar -xOf /root/my-app.tar repositories 2>/dev/null; } | grep -q "my-app"'
}

q6() {
  local S C; C=$(kc -n q6 get deploy web-app-canary -o json 2>/dev/null)
  check 1 "web-app scaled to 8 replicas" eq "$(kc -n q6 get deploy web-app -o jsonpath='{.spec.replicas}')" 8
  check 2 "web-app-canary: 2 replicas, pod labels app=webapp, version=v2" sh -c '
    echo "$1" | jq -e ".spec.replicas==2 and .spec.template.metadata.labels.app==\"webapp\" and .spec.template.metadata.labels.version==\"v2\""' _ "$C"
  check 1 "canary selector does not also match the v1 pods" sh -c 'echo "$1" | jq -e ".spec.selector.matchLabels.version==\"v2\""' _ "$C"
  waitfor "$WAIT" avail_all q6 web-app-canary
  check 1 "web-app-canary fully available" avail_all q6 web-app-canary
  check 1 "web-service selector unchanged (app=webapp only)" sh -c 'echo "$1" | jq -e ".spec.selector == {\"app\":\"webapp\"}"' _ "$(kc -n q6 get svc web-service -o json)"
  waitfor "$WAIT" sh -c '[ "$(kubectl -n q6 get endpoints web-service -o json | jq "[.subsets[]?.addresses[]?] | length")" = 10 ]'
  check 2 "web-service has 10 ready endpoints (8 v1 + 2 v2)" eq "$(kc -n q6 get endpoints web-service -o json | jq '[.subsets[]?.addresses[]?] | length')" 10
}

q7() {
  local L; L=$(kc -n q7 get pods -o json 2>/dev/null)
  check 1 "frontend labelled role=frontend" sh -c 'echo "$1" | jq -e ".items[] | select(.metadata.name==\"frontend\") | .metadata.labels.role==\"frontend\""' _ "$L"
  check 2 "backend labelled role=backend" sh -c 'echo "$1" | jq -e ".items[] | select(.metadata.name==\"backend\") | .metadata.labels.role==\"backend\""' _ "$L"
  check 2 "database labelled role=db" sh -c 'echo "$1" | jq -e ".items[] | select(.metadata.name==\"database\") | .metadata.labels.role==\"db\""' _ "$L"
  check 1 "NetworkPolicies left untouched" sh -c '
    [ "$(kubectl -n q7 get netpol -o json | jq -S "[.items[] | {name: .metadata.name, spec: .spec}] | sort_by(.name)" | md5sum | cut -d" " -f1)" = "$(cat /opt/.scenario/q7-netpol.md5)" ]'
}

q8() {
  check 1 "/root/broken-deploy.yaml now uses apiVersion apps/v1" grep -Eq '^apiVersion:[[:space:]]*apps/v1[[:space:]]*$' /root/broken-deploy.yaml
  check 1 "/root/broken-deploy.yaml has a selector" grep -Eq '^[[:space:]]+selector:' /root/broken-deploy.yaml
  local D; D=$(kc -n q8 get deploy broken-deploy -o json 2>/dev/null)
  check 2 "Deployment q8/broken-deploy exists, selector matches the pod labels" sh -c '
    echo "$1" | jq -e ".spec.selector.matchLabels as \$s | .spec.template.metadata.labels as \$l | (\$s|length) > 0 and ([\$s|to_entries[] | select(\$l[.key] != .value)] | length == 0)"' _ "$D"
  waitfor "$WAIT" avail_all q8 broken-deploy
  check 1 "2 replicas requested" sh -c 'echo "$1" | jq -e ".spec.replicas==2"' _ "$D"
  check 1 "all replicas available" avail_all q8 broken-deploy
}

q9() {
  check 2 "nginx:1.25 was rolled out" sh -c '
    kubectl -n q9 get rs -o json | jq -e "[.items[] | select(.metadata.ownerReferences[]?.name==\"app-v1\") | select(.spec.template.spec.containers[0].image==\"nginx:1.25\")] | length > 0"'
  check 2 "rolled back: current image is nginx:1.20" eq "$(kc -n q9 get deploy app-v1 -o jsonpath='{.spec.template.spec.containers[0].image}')" nginx:1.20
  waitfor "$WAIT" avail_all q9 app-v1
  check 1 "rollback finished, all replicas available" avail_all q9 app-v1
}

q10() {
  local R; R=$(kc -n q10 get deploy api-deploy -o json | jq -c '.spec.template.spec.containers[0].readinessProbe // {}' 2>/dev/null)
  check 3 "readiness probe: httpGet /ready on port 8080" sh -c 'echo "$1" | jq -e ".httpGet.path==\"/ready\" and (.httpGet.port|tostring)==\"8080\""' _ "$R"
  check 1 "initialDelaySeconds: 5" sh -c 'echo "$1" | jq -e ".initialDelaySeconds==5"' _ "$R"
  check 1 "periodSeconds: 10" sh -c 'echo "$1" | jq -e ".periodSeconds==10"' _ "$R"
  waitfor "$WAIT" avail_all q10 api-deploy
  check 2 "rollout completed and every pod is Ready" avail_all q10 api-deploy
}

q11() {
  local S; S=$(kc -n q11 get deploy secure-app -o json 2>/dev/null)
  check 2 "pod-level securityContext.runAsUser: 1000" sh -c 'echo "$1" | jq -e ".spec.template.spec.securityContext.runAsUser==1000"' _ "$S"
  check 2 "container app adds capability NET_ADMIN" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[] | select(.name==\"app\") | .securityContext.capabilities.add[]?] | index(\"NET_ADMIN\")"' _ "$S"
  waitfor "$WAIT" avail_all q11 secure-app
  check 1 "secure-app rolled out and available" avail_all q11 secure-app
}

q12() {
  check 2 "web-svc selector matches the web-app pods" sh -c '
    echo "$1" | jq -e ".spec.selector as \$s | (\$s|length) > 0 and ([\$s|to_entries[] | select((.key==\"app\" and .value==\"webapp\") or (.key==\"tier\" and .value==\"frontend\")) ] | length) == (\$s|length)"' _ "$(kc -n q12 get svc web-svc -o json)"
  check 2 "web-svc has 2 endpoints" eq "$(kc -n q12 get endpoints web-svc -o json | jq '[.subsets[]?.addresses[]?] | length')" 2
}

q13() {
  local S; S=$(kc -n q13 get svc api-nodeport -o json 2>/dev/null)
  check 2 "Service q13/api-nodeport is type NodePort selecting app=api" sh -c 'echo "$1" | jq -e ".spec.type==\"NodePort\" and .spec.selector.app==\"api\""' _ "$S"
  check 2 "port 80 -> targetPort 9090" sh -c 'echo "$1" | jq -e "[.spec.ports[] | select(.port==80 and ((.targetPort|tostring)==\"9090\"))] | length > 0"' _ "$S"
  check 1 "Service has endpoints (pods selected)" ge "$(kc -n q13 get endpoints api-nodeport -o json | jq '[.subsets[]?.addresses[]?] | length')" 1
}

q14() {
  local I; I=$(kc -n q14 get ingress web-ingress -o json 2>/dev/null)
  check 1 "Ingress q14/web-ingress exists" sh -c '[ -n "$1" ]' _ "$I"
  check 2 "rule for host web.example.com" sh -c 'echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"web.example.com\")] | length > 0"' _ "$I"
  check 2 "path / with pathType Prefix" sh -c '
    echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"web.example.com\") | .http.paths[]? | select(.path==\"/\" and .pathType==\"Prefix\")] | length > 0"' _ "$I"
  check 2 "backend Service web-svc port 8080" sh -c '
    echo "$1" | jq -e "[.spec.rules[]?.http.paths[]? | select(.path==\"/\") | .backend.service | select(.name==\"web-svc\" and .port.number==8080)] | length > 0"' _ "$I"
}

q15() {
  local I; I=$(kc -n q15 get ingress api-ingress -o json 2>/dev/null)
  check 1 "/root/fix-ingress.yaml has a valid pathType" grep -Eq 'pathType:[[:space:]]*(Prefix|Exact|ImplementationSpecific)[[:space:]]*$' /root/fix-ingress.yaml
  check 2 "Ingress q15/api-ingress applied with a valid pathType for /api" sh -c '
    echo "$1" | jq -e "[.spec.rules[]?.http.paths[]? | select(.path==\"/api\" and (.pathType==\"Prefix\" or .pathType==\"Exact\" or .pathType==\"ImplementationSpecific\"))] | length > 0"' _ "$I"
  check 2 "/api routes to api-svc port 8080" sh -c '
    echo "$1" | jq -e "[.spec.rules[]?.http.paths[]? | select(.path==\"/api\") | .backend.service | select(.name==\"api-svc\" and .port.number==8080)] | length > 0"' _ "$I"
}

q16() {
  local P; P=$(kc -n q16 get pod resource-pod -o json 2>/dev/null)
  check 1 "Pod q16/resource-pod runs nginx and is Running" sh -c 'echo "$1" | jq -e "(.spec.containers[0].image|test(\"nginx\")) and .status.phase==\"Running\""' _ "$P"
  check 2 "CPU limit is half the quota's limits.cpu (2 CPU)" jqe "$P" "$JQ_UNITS (.spec.containers[0].resources.limits.cpu | cpu) == 2000"
  check 2 "memory limit is half the quota's limits.memory (4Gi)" jqe "$P" "$JQ_UNITS (.spec.containers[0].resources.limits.memory | mem) == 4096"
  check 2 "requests at least 100m CPU and 128Mi memory" jqe "$P" "$JQ_UNITS .spec.containers[0].resources.requests | ((.cpu|cpu) >= 100 and (.memory|mem) >= 128)"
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
