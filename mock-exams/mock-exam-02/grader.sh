#!/bin/bash
# Mock Exam 02 grading rubric. Points per requirement; each question's points sum to its weight.
# Embedded into background.sh by tools/sync.py — edit here, then run sync.
EXAM_NAME="Mock Exam 02"
EXAM_QUESTIONS=5
EXAM_PASS_PCT=66
EXAM_TROUBLESHOOT_Q=5
EXAM_Q1_TITLE="ConfigMap & Secret injection";      EXAM_Q1_POINTS=7
EXAM_Q2_TITLE="Rolling update & rollback";         EXAM_Q2_POINTS=8
EXAM_Q3_TITLE="Pod Security Standards & Jobs";     EXAM_Q3_POINTS=8
EXAM_Q4_TITLE="Node maintenance";                  EXAM_Q4_POINTS=7
EXAM_Q5_TITLE="Troubleshooting (kubelet)";         EXAM_Q5_POINTS=10

q1() {
  local D POD E
  D=$(kc -n apps get deploy worker -o json 2>/dev/null)
  check 1 "ConfigMap apps/svc-config has TIMEOUT=30 and RETRIES=5" sh -c '[ "$1" = 30 ] && [ "$2" = 5 ]' _ \
    "$(kc -n apps get cm svc-config -o jsonpath='{.data.TIMEOUT}')" "$(kc -n apps get cm svc-config -o jsonpath='{.data.RETRIES}')"
  check 1 "Secret apps/svc-token has API_KEY=abc123xyz" eq "$(kc -n apps get secret svc-token -o jsonpath='{.data.API_KEY}' | base64 -d 2>/dev/null)" abc123xyz
  waitfor "$WAIT" sh -c 'kubectl -n apps get deploy worker -o jsonpath="{.status.availableReplicas}" | grep -qx 2'
  check 1 "Deployment apps/worker: 2 replicas, both available" sh -c 'echo "$1" | jq -e ".spec.replicas==2 and .status.availableReplicas==2"' _ "$(kc -n apps get deploy worker -o json)"
  POD=$(kc -n apps get pods -o json | jq -r '[.items[] | select(.metadata.name|startswith("worker-")) | select(.status.phase=="Running") | .metadata.name][0] // empty')
  E=$( [ -n "$POD" ] && kc -n apps exec "$POD" -- env)
  check 1 "TIMEOUT and RETRIES come from svc-config (not hard-coded) and are set in the pod" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[0] | (.envFrom[]?.configMapRef.name), (.env[]?.valueFrom.configMapKeyRef.name)] | index(\"svc-config\")" &&
    echo "$2" | grep -qx TIMEOUT=30 && echo "$2" | grep -qx RETRIES=5' _ "$D" "$E"
  check 2 "API_KEY comes from Secret svc-token and is set in the pod" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[0] | (.envFrom[]?.secretRef.name), (.env[]?.valueFrom.secretKeyRef.name)] | index(\"svc-token\")" &&
    echo "$2" | grep -qx API_KEY=abc123xyz' _ "$D" "$E"
  check 1 "whole ConfigMap mounted as files at /etc/svc" sh -c '[ -n "$1" ] && kubectl -n apps exec "$1" -- cat /etc/svc/TIMEOUT | grep -qx 30' _ "$POD"
}

q2() {
  local D RS; D=$(kc -n apps get deploy api -o json 2>/dev/null)
  RS=$(kc -n apps get rs -o json 2>/dev/null)
  check 1 "strategy maxUnavailable=1" sh -c 'echo "$1" | jq -e ".spec.strategy.rollingUpdate.maxUnavailable|tostring==\"1\""' _ "$D"
  check 1 "strategy maxSurge=1" sh -c 'echo "$1" | jq -e ".spec.strategy.rollingUpdate.maxSurge|tostring==\"1\""' _ "$D"
  check 1 "nginx:1.28 was rolled out at some point" sh -c '
    echo "$1" | jq -e "[.items[] | select(.metadata.ownerReferences[]?.name==\"api\") | select(.spec.template.spec.containers[0].image==\"nginx:1.28\")] | length > 0"' _ "$RS"
  check 2 "final image is nginx:1.27 (rolled back, not left on 1.28)" eq "$(echo "$D" | jq -r '.spec.template.spec.containers[0].image')" nginx:1.27
  check 1 "rollout history shows the rollouts and the rollback (3+ revisions)" ge "$(kc -n apps rollout history deploy/api | grep -c '^[0-9]')" 3
  waitfor "$WAIT" sh -c 'kubectl -n apps get deploy api -o jsonpath="{.status.availableReplicas}" | grep -qx 4'
  check 1 "all 4 replicas available" eq "$(kc -n apps get deploy api -o jsonpath='{.status.availableReplicas}')" 4
  check 1 "no api pod still runs nginx:1.25 or 1.28" sh -c '
    echo "$1" | jq -e "[.items[] | select(.metadata.name|startswith(\"api-\")) | select(.spec.containers[0].image|test(\"1\\\\.28|1\\\\.25\"))] | length == 0"' _ "$(kc -n apps get pods -o json)"
}

q3() {
  local J S C; J=$(kc -n locked get job compliant-job -o json 2>/dev/null)
  S=$(echo "$J" | jq -c '.spec.template.spec // {}' 2>/dev/null); C=$(echo "$J" | jq -c '.spec.template.spec.containers[0].securityContext // {}' 2>/dev/null)
  check 2 "namespace locked enforces restricted" eq "$(kc get ns locked -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}')" restricted
  check 1 "Job locked/compliant-job runs busybox" has "$(echo "$J" | jq -r '.spec.template.spec.containers[0].image')" busybox
  waitfor "$WAIT" sh -c 'kubectl -n locked get job compliant-job -o jsonpath="{.status.succeeded}" | grep -qE "^[1-9]"'
  check 2 "Job completed successfully (pod admitted under restricted)" ge "$(kc -n locked get job compliant-job -o jsonpath='{.status.succeeded}')" 1
  check 1 "runAsNonRoot: true (pod or container level)" sh -c '
    [ "$(echo "$1" | jq -r ".securityContext.runAsNonRoot // false")" = true ] || [ "$(echo "$2" | jq -r ".runAsNonRoot // false")" = true ]' _ "$S" "$C"
  check 1 "allowPrivilegeEscalation: false and capabilities drop ALL" sh -c '
    echo "$1" | jq -e ".allowPrivilegeEscalation==false and ((.capabilities.drop // []) | index(\"ALL\"))"' _ "$C"
  check 1 "seccompProfile RuntimeDefault (pod or container level)" sh -c '
    [ "$(echo "$1" | jq -r ".securityContext.seccompProfile.type // empty")" = RuntimeDefault ] || [ "$(echo "$2" | jq -r ".seccompProfile.type // empty")" = RuntimeDefault ]' _ "$S" "$C"
}

q4() {
  check 2 "node01 was cordoned/drained during the exam" test -f /opt/.drained
  check 1 "node01 is back in service (uncordoned)" eq "$(kc get node node01 -o jsonpath='{.spec.unschedulable}')" ""
  check 1 "resilient scaled to 5" eq "$(kc get deploy resilient -o jsonpath='{.spec.replicas}')" 5
  waitfor "$WAIT" sh -c 'kubectl get deploy resilient -o jsonpath="{.status.availableReplicas}" | grep -qx 5'
  check 1 "all 5 resilient replicas available" eq "$(kc get deploy resilient -o jsonpath='{.status.availableReplicas}')" 5
  check 1 "node01 is running resilient pods again" ge "$(kc get pods -o json --field-selector spec.nodeName=node01 | jq '[.items[] | select(.metadata.name|startswith("resilient-"))] | length')" 1
  check 1 "both nodes Ready" eq "$(kc get nodes --no-headers | grep -cw Ready)" 2
}

q5() {
  if [ ! -f /opt/.broke2 ]; then note "not attempted: /opt/break2.sh was never run"; MAX=10; return; fi
  check 2 "kubelet is running on node01" on_node01 'systemctl is-active --quiet kubelet'
  check 1 "kubelet is enabled on node01 (survives a reboot)" on_node01 'systemctl is-enabled --quiet kubelet'
  check 2 "kubelet config points at a client CA file that exists" on_node01 \
    'f=$(grep -oP "(?<=clientCAFile: ).*" /var/lib/kubelet/config.yaml) && test -s "$f"'
  waitfor "$WAIT" sh -c 'kubectl get node node01 --no-headers | grep -qw Ready'
  check 3 "node01 is Ready" sh -c 'kubectl get node node01 --no-headers | grep -qw Ready'
  check 1 "kubectl get pods -A works" kc get pods -A
  check 1 "no pod in default is stuck Pending" sh -c '! kubectl get pods --no-headers | grep -q Pending'
}
