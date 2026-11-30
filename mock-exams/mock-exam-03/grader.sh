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
