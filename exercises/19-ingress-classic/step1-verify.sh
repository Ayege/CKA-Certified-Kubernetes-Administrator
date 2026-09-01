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
kubectl get ns exercise-19 >/dev/null 2>&1 || need "namespace exercise-19 missing"
assert_eq "$(kubectl -n exercise-19 get deploy web-app -o jsonpath='{.spec.replicas}' 2>/dev/null)" "2" "web-app has 2 replicas"
assert_eq "$(kubectl -n exercise-19 get deploy api-app -o jsonpath='{.spec.replicas}' 2>/dev/null)" "2" "api-app has 2 replicas"
assert_eq "$(kubectl -n exercise-19 get svc web-service -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)" "80" "web-service on port 80"
assert_eq "$(kubectl -n exercise-19 get svc api-service -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)" "8080" "api-service on port 8080"

I=$(kubectl -n exercise-19 get ingress app-ingress -o json 2>/dev/null)
[ -z "$I" ] && need "Ingress exercise-19/app-ingress not found"
assert_ne "$(echo "$I" | jq -r '.spec.ingressClassName // "null"')" "null" "ingressClassName is set (without it no controller claims it)"
API=$(echo "$I" | jq -c '[.spec.rules[].http.paths[] | select(.path=="/api")][0]')
[ "$API" = "null" ] && bad "no /api path rule" || {
  assert_eq "$(echo "$API" | jq -r '.pathType')" "Prefix" "/api uses pathType Prefix"
  assert_eq "$(echo "$API" | jq -r '.backend.service.name')" "api-service" "/api routes to api-service"
  assert_eq "$(echo "$API" | jq -r '.backend.service.port.number')" "8080" "/api targets port 8080"; }
ROOT=$(echo "$I" | jq -c '[.spec.rules[].http.paths[] | select(.path=="/")][0]')
[ "$ROOT" = "null" ] && bad "no / path rule" || {
  assert_eq "$(echo "$ROOT" | jq -r '.pathType')" "Prefix" "/ uses pathType Prefix"
  assert_eq "$(echo "$ROOT" | jq -r '.backend.service.name')" "web-service" "/ routes to web-service"
  assert_eq "$(echo "$ROOT" | jq -r '.backend.service.port.number')" "80" "/ targets port 80"; }

for _ in $(seq 1 20); do
  A=$(kubectl -n exercise-19 get ingress app-ingress -o jsonpath='{.status.loadBalancer.ingress[0].ip}{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
  [ -n "$A" ] && break; sleep 3
done
[ -n "$A" ] && ok "Ingress has been assigned an address ($A)" \
            || bad "Ingress still has no address — check that ingressClassName matches 'k get ingressclass'"
E=$(kubectl -n exercise-19 get endpoints web-service -o json 2>/dev/null | jq -r '[.subsets[]?.addresses[]?] | length')
assert_ge "$E" 2 "web-service has backing endpoints"
done_or_die
