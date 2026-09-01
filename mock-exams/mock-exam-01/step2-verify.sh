#!/bin/bash
export KUBECONFIG=${KUBECONFIG:-/root/.kube/config}
if ! command -v jq >/dev/null 2>&1; then
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq jq >/dev/null 2>&1
fi
command -v jq >/dev/null 2>&1 || { echo "  [FAIL] jq missing. Run: apt-get install -y jq"; exit 1; }
FAILED=0
ok()   { echo "  [PASS] $1"; }
bad()  { echo "  [FAIL] $1"; FAILED=1; }
need() { echo "  [FAIL] $1"; exit 1; }
assert_eq()       { if [ "$1" = "$2" ]; then ok "$3"; else bad "$3 (got '$1', want '$2')"; fi; }
assert_ne()       { if [ "$1" != "$2" ]; then ok "$3"; else bad "$3 (value is '$1')"; fi; }
assert_contains() { case "$1" in *"$2"*) ok "$3" ;; *) bad "$3 (missing '$2')" ;; esac; }
assert_cmd()      { local l="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$l"; else bad "$l"; fi; }
assert_ge()       { if [ "${1:-0}" -ge "$2" ] 2>/dev/null; then ok "$3"; else bad "$3 (got '${1:-0}', want >= $2)"; fi; }
waitfor() { # waitfor <seconds> <cmd...>
  local n=$1; shift
  for _ in $(seq 1 "$n"); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done
  return 1
}
done_or_die() {
  if [ "$FAILED" -eq 0 ]; then echo; echo "All checks passed."; exit 0
  else echo; echo "Some checks failed. Fix them and press Check again."; exit 1; fi
}
D=$(kubectl -n ops get deploy nightly -o json 2>/dev/null)
[ -z "$D" ] && need "deployment ops/nightly not found"
assert_eq "$(echo "$D" | jq -r '.spec.replicas')" "2" "2 replicas requested"
assert_contains "$(echo "$D" | jq -r '.spec.template.spec.containers[0].image')" "busybox" "busybox image"
SEL=$(echo "$D" | jq -r '.spec.template.spec.nodeSelector.workload // ""')
AFF=$(echo "$D" | jq -r '[.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[]?.matchExpressions[]? | select(.key=="workload") | .values[]] | join(",")' 2>/dev/null)
{ [ "$SEL" = "batch" ] || [ "$AFF" = "batch" ]; } && ok "pinned to workload=batch" || bad "no nodeSelector/nodeAffinity for workload=batch"
assert_ge "$(echo "$D" | jq -r '[.spec.template.spec.tolerations[]? | select(.key=="batch")] | length')" 1 "tolerates the batch taint"
assert_eq "$(kubectl get node node01 -o jsonpath='{.metadata.labels.workload}' 2>/dev/null)" "batch" "node01 labelled workload=batch"
assert_contains "$(kubectl get node node01 -o jsonpath='{range .spec.taints[*]}{.key}={.value}:{.effect} {end}' 2>/dev/null)" "batch=true:NoSchedule" "node01 tainted batch=true:NoSchedule"
waitfor 25 sh -c 'kubectl -n ops get deploy nightly -o jsonpath="{.status.availableReplicas}" | grep -qx 2'
assert_eq "$(kubectl -n ops get deploy nightly -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "2" "both replicas available"
assert_eq "$(kubectl -n ops get pods -o json 2>/dev/null | jq -r '[.items[] | select(.metadata.name | startswith("nightly-")) | select(.spec.nodeName != null and .spec.nodeName != "node01")] | length')" "0" "no pods landed on the control plane"
done_or_die
