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
kubectl get ns exercise-16 >/dev/null 2>&1 || need "namespace exercise-16 missing"
D=$(kubectl -n exercise-16 get deploy load-app -o json 2>/dev/null)
[ -z "$D" ] && need "deployment exercise-16/load-app not found"
assert_eq "$(echo "$D" | jq -r '.spec.template.spec.containers[0].resources.requests.cpu')" "50m" "CPU request 50m (required for Utilization)"
assert_eq "$(echo "$D" | jq -r '.spec.template.spec.containers[0].resources.limits.cpu')" "100m" "CPU limit 100m"
assert_eq "$(kubectl -n exercise-16 get svc load-svc -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)" "80" "service load-svc on port 80"

H=$(kubectl -n exercise-16 get hpa -o json 2>/dev/null | jq -c '[.items[] | select(.spec.scaleTargetRef.name=="load-app")][0]')
[ "$H" = "null" ] || [ -z "$H" ] && need "no HPA targeting load-app"
assert_eq "$(echo "$H" | jq -r '.spec.minReplicas')" "1" "minReplicas 1"
assert_eq "$(echo "$H" | jq -r '.spec.maxReplicas')" "5" "maxReplicas 5"
assert_eq "$(echo "$H" | jq -r '.spec.scaleTargetRef.kind')" "Deployment" "targets a Deployment"
T=$(echo "$H" | jq -r '.spec.metrics[0].resource.target.type')
assert_eq "$T" "Utilization" "target type is Utilization (not AverageValue)"
assert_eq "$(echo "$H" | jq -r '.spec.metrics[0].resource.target.averageUtilization')" "50" "averageUtilization 50"
assert_eq "$(echo "$H" | jq -r '.spec.metrics[0].resource.name')" "cpu" "metric is cpu"
if kubectl top pods -n exercise-16 >/dev/null 2>&1; then
  ok "metrics-server is serving pod metrics"
else
  echo "  [info] metrics not ready yet — the HPA will read <unknown> until it is"
fi
done_or_die
