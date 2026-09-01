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
kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1 || need "Gateway API CRDs are not installed yet — wait for setup and retry"
kubectl get ns exercise-15 >/dev/null 2>&1 || need "namespace exercise-15 missing"
GC=$(kubectl get gatewayclass -o json 2>/dev/null | jq -r '[.items[].metadata.name] | join(",")')
[ -n "$GC" ] && ok "GatewayClass available: $GC" || bad "no GatewayClass found"

G=$(kubectl -n exercise-15 get gateway web-gateway -o json 2>/dev/null)
[ -z "$G" ] && need "Gateway exercise-15/web-gateway not found"
CLASS=$(echo "$G" | jq -r '.spec.gatewayClassName')
assert_contains "$GC" "$CLASS" "gatewayClassName '$CLASS' matches a real GatewayClass"
assert_eq "$(echo "$G" | jq -r '.spec.listeners[0].port')" "80" "listener on port 80"
assert_eq "$(echo "$G" | jq -r '.spec.listeners[0].protocol')" "HTTP" "listener protocol HTTP"

assert_eq "$(kubectl -n exercise-15 get deploy web -o jsonpath='{.spec.replicas}' 2>/dev/null)" "2" "deployment web has 2 replicas"
assert_eq "$(kubectl -n exercise-15 get svc web-svc -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)" "80" "service web-svc on port 80"

R=$(kubectl -n exercise-15 get httproute web-route -o json 2>/dev/null)
[ -z "$R" ] && need "HTTPRoute exercise-15/web-route not found"
assert_eq "$(echo "$R" | jq -r '.spec.parentRefs[0].name')" "web-gateway" "HTTPRoute parentRef is web-gateway"
assert_eq "$(echo "$R" | jq -r '.spec.rules[0].matches[0].path.type')" "PathPrefix" "path match type PathPrefix"
assert_eq "$(echo "$R" | jq -r '.spec.rules[0].matches[0].path.value')" "/" "path prefix /"
assert_eq "$(echo "$R" | jq -r '.spec.rules[0].backendRefs[0].name')" "web-svc" "backend is web-svc"
assert_eq "$(echo "$R" | jq -r '.spec.rules[0].backendRefs[0].port')" "80" "backend port 80"
echo "  [info] Programmed=$(echo "$G" | jq -r '[.status.conditions[]? | select(.type=="Programmed") | .status] | join("")') — no controller is running here, so False is expected"
done_or_die
