#!/bin/bash
# Mock Exam 01 grading rubric. Points per requirement; each question's points sum to its weight.
# Embedded into background.sh by tools/sync.py — edit here, then run sync.
EXAM_NAME="Mock Exam 01"
EXAM_QUESTIONS=5
EXAM_PASS_PCT=66
EXAM_TROUBLESHOOT_Q=5
EXAM_Q1_TITLE="RBAC (Cluster Architecture)";       EXAM_Q1_POINTS=8
EXAM_Q2_TITLE="Scheduling (Workloads & Scheduling)"; EXAM_Q2_POINTS=7
EXAM_Q3_TITLE="NetworkPolicy (Services & Networking)"; EXAM_Q3_POINTS=9
EXAM_Q4_TITLE="Storage";                           EXAM_Q4_POINTS=6
EXAM_Q5_TITLE="Troubleshooting";                   EXAM_Q5_POINTS=10

q1() {
  local AS="--as=system:serviceaccount:ops:ci-reader" CR RB
  CR=$(kc get clusterrole log-reader -o json 2>/dev/null)
  RB=$(kc -n ops get rolebinding ci-log-access -o json 2>/dev/null)
  check 1 "ServiceAccount ops/ci-reader exists" kc -n ops get sa ci-reader
  check 1 "ClusterRole log-reader covers get+list on pods and pods/log" sh -c '
    echo "$1" | jq -e "[.rules[] | select((.resources|index(\"pods\")) and (.verbs|index(\"get\")) and (.verbs|index(\"list\")))] | length > 0" &&
    echo "$1" | jq -e "[.rules[] | select((.resources|index(\"pods/log\")) and (.verbs|index(\"get\")))] | length > 0"' _ "$CR"
  check 2 "RoleBinding (not ClusterRoleBinding) ops/ci-log-access: ClusterRole log-reader -> ops:ci-reader" sh -c '
    echo "$1" | jq -e ".roleRef.kind==\"ClusterRole\" and .roleRef.name==\"log-reader\" and
      ([.subjects[]? | select(.kind==\"ServiceAccount\" and .name==\"ci-reader\" and .namespace==\"ops\")] | length > 0)"' _ "$RB"
  check 1 "ci-reader can read pod logs in ops" eq "$(kc auth can-i get pods/log -n ops $AS)" yes
  check 1 "ci-reader can list pods in ops" eq "$(kc auth can-i list pods -n ops $AS)" yes
  check 1 "ci-reader cannot read pod logs in data (grant is ops-only)" eq "$(kc auth can-i get pods/log -n data $AS)" no
  check 1 "ci-reader cannot exec into or delete pods" sh -c '[ "$1" = no ] && [ "$2" = no ]' _ \
    "$(kc auth can-i create pods/exec -n ops $AS)" "$(kc auth can-i delete pods -n ops $AS)"
}

q2() {
  local D; D=$(kc -n ops get deploy nightly -o json 2>/dev/null)
  check 1 "Deployment ops/nightly: 2 replicas of busybox" sh -c 'echo "$1" | jq -e ".spec.replicas==2 and (.spec.template.spec.containers[0].image|test(\"busybox\"))"' _ "$D"
  check 1 "pods restricted to nodes labelled workload=batch (nodeSelector or required nodeAffinity)" sh -c '
    echo "$1" | jq -e "(.spec.template.spec.nodeSelector.workload==\"batch\") or
      ([.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[]?.matchExpressions[]? | select(.key==\"workload\" and (.values|index(\"batch\")))] | length > 0)"' _ "$D"
  check 1 "pods tolerate batch=true:NoSchedule" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.tolerations[]? | select(.key==\"batch\" and (.effect==\"NoSchedule\" or .effect==null))] | length > 0"' _ "$D"
  check 1 "node01 labelled workload=batch" eq "$(kc get node node01 -o jsonpath='{.metadata.labels.workload}')" batch
  check 1 "node01 tainted batch=true:NoSchedule" has "$(kc get node node01 -o jsonpath='{range .spec.taints[*]}{.key}={.value}:{.effect} {end}')" "batch=true:NoSchedule"
  waitfor "$WAIT" sh -c 'kubectl -n ops get deploy nightly -o jsonpath="{.status.availableReplicas}" | grep -qx 2'
  check 1 "both replicas available" eq "$(kc -n ops get deploy nightly -o jsonpath='{.status.availableReplicas}')" 2
  check 1 "every nightly pod runs on node01, none on controlplane" sh -c '
    echo "$1" | jq -e "[.items[] | select(.metadata.name|startswith(\"nightly-\"))] as \$p | (\$p|length) > 0 and ([\$p[] | select(.spec.nodeName != \"node01\")] | length == 0)"' _ "$(kc -n ops get pods -o json)"
}

q3() {
  local DD P; DD=$(kc -n data get netpol default-deny-ingress -o json 2>/dev/null)
  P=$(kc -n data get netpol cache-lockdown -o json 2>/dev/null)
  check 1 "default-deny-ingress exists and selects every pod in data" sh -c 'echo "$1" | jq -e ".spec.podSelector == {}"' _ "$DD"
  check 1 "default-deny-ingress has no ingress rules and covers Ingress" sh -c '
    echo "$1" | jq -e "((.spec.ingress // []) | length == 0) and ((.spec.policyTypes // [\"Ingress\"]) | index(\"Ingress\"))"' _ "$DD"
  check 1 "cache-lockdown selects only app=cache" sh -c 'echo "$1" | jq -e ".spec.podSelector.matchLabels == {\"app\":\"cache\"}"' _ "$P"
  check 2 "source is the edge namespace (namespaceSelector)" sh -c '
    echo "$1" | jq -e ".spec.ingress[0].from[0].namespaceSelector.matchLabels as \$m | (\$m.name==\"edge\" or \$m[\"kubernetes.io/metadata.name\"]==\"edge\")"' _ "$P"
  check 1 "exactly one allowed source peer" sh -c 'echo "$1" | jq -e "(.spec.ingress|length)==1 and (.spec.ingress[0].from|length)==1"' _ "$P"
  check 1 "only port 6379" sh -c 'echo "$1" | jq -e "(.spec.ingress[0].ports|length)==1 and .spec.ingress[0].ports[0].port==6379"' _ "$P"
  check 1 "protocol TCP" sh -c 'echo "$1" | jq -e "(.spec.ingress[0].ports[0].protocol // \"TCP\")==\"TCP\""' _ "$P"
  check 1 "no ipBlock widening the source" sh -c 'echo "$1" | jq -e "[.spec.ingress[]?.from[]?.ipBlock // empty] | length == 0"' _ "$P"
}

q4() {
  local SC PV C; SC=$(kc get sc exam-local -o json 2>/dev/null); PV=$(kc get pv exam-pv -o json 2>/dev/null)
  C=$(kc -n data get pvc exam-pvc -o json 2>/dev/null)
  check 1 "StorageClass exam-local: no-provisioner + WaitForFirstConsumer" sh -c '
    echo "$1" | jq -e ".provisioner==\"kubernetes.io/no-provisioner\" and .volumeBindingMode==\"WaitForFirstConsumer\""' _ "$SC"
  check 1 "exam-local is the default StorageClass" sh -c '
    echo "$1" | jq -e ".metadata.annotations[\"storageclass.kubernetes.io/is-default-class\"]==\"true\""' _ "$SC"
  check 1 "PV exam-pv: 2Gi, RWO, class exam-local, local /mnt/exam-pv, pinned to controlplane" sh -c '
    echo "$1" | jq -e ".spec.capacity.storage==\"2Gi\" and (.spec.accessModes|index(\"ReadWriteOnce\")) and .spec.storageClassName==\"exam-local\" and .spec.local.path==\"/mnt/exam-pv\" and
      ([.spec.nodeAffinity.required.nodeSelectorTerms[]?.matchExpressions[]?.values[]?] | index(\"controlplane\"))"' _ "$PV"
  check 1 "PVC data/exam-pvc picked up the default class (2Gi, RWO)" sh -c '
    echo "$1" | jq -e ".spec.storageClassName==\"exam-local\" and .spec.resources.requests.storage==\"2Gi\""' _ "$C"
  waitfor "$WAIT" sh -c 'kubectl -n data get pvc exam-pvc -o jsonpath="{.status.phase}" | grep -qx Bound'
  check 1 "PVC is Bound" eq "$(kc -n data get pvc exam-pvc -o jsonpath='{.status.phase}')" Bound
  check 1 "pod writer Running with exam-pvc mounted at /srv" sh -c '
    echo "$1" | jq -e ".status.phase==\"Running\" and
      ([.spec.volumes[]? | select(.persistentVolumeClaim.claimName==\"exam-pvc\") | .name] as \$v |
       [.spec.containers[0].volumeMounts[]? | select(.mountPath==\"/srv\" and (.name as \$n | \$v | index(\$n)))] | length > 0)"' _ "$(kc -n data get pod writer -o json)"
}

q5() {
  if [ ! -f /opt/.broke ]; then note "not attempted: /opt/break.sh was never run"; MAX=10; return; fi
  waitfor "$WAIT" kubectl get --raw=/readyz
  api_check
  local want; want=$(grep -oP '(?<=--etcd-servers=)\S+' /opt/.scenario/kube-apiserver.yaml.orig 2>/dev/null)
  check 2 "kube-apiserver points at the real etcd endpoint again" sh -c \
    'grep -q -- "--etcd-servers=$1\$" /etc/kubernetes/manifests/kube-apiserver.yaml || grep -q -- "--etcd-servers=$1 " /etc/kubernetes/manifests/kube-apiserver.yaml' _ "$want"
  check 3 "API server answers /readyz" kc get --raw=/readyz
  check 1 "kubectl get nodes works" kc get nodes
  check 1 "kubectl get pods -A works" kc get pods -A
  check 2 "every node Ready" sh -c 'out=$(kubectl get nodes --no-headers) && [ -n "$out" ] && ! echo "$out" | grep -qv " Ready"'
  check 1 "control-plane static pods all Running" sh -c '
    p=$(kubectl -n kube-system get pods -l tier=control-plane --no-headers) && [ -n "$p" ] &&
    ! echo "$p" | awk "{print \$3}" | grep -qv Running'
}
