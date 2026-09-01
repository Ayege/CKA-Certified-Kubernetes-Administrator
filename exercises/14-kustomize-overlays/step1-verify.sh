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
B=/root/kustomize-lab
for f in base/deployment.yaml base/service.yaml base/kustomization.yaml overlays/staging/kustomization.yaml; do
  [ -f "$B/$f" ] && ok "$f exists" || bad "$f missing"
done
[ "$FAILED" -eq 1 ] && done_or_die
kubectl kustomize "$B/overlays/staging" >/dev/null 2>&1 \
  && ok "overlay builds cleanly with kubectl kustomize" \
  || bad "kubectl kustomize failed on the staging overlay — fix the syntax first"
kubectl get ns exercise-14 >/dev/null 2>&1 || need "namespace exercise-14 missing"
D=$(kubectl -n exercise-14 get deploy app -o json 2>/dev/null)
[ -z "$D" ] && need "deployment exercise-14/app not found — did you apply the overlay?"
assert_eq "$(echo "$D" | jq -r '.spec.replicas')" "3" "overlay patched replicas to 3"
assert_contains "$(echo "$D" | jq -r '.spec.template.spec.containers[0].image')" "nginx:1.27" "base image nginx:1.27"
assert_eq "$(echo "$D" | jq -r '.spec.template.metadata.labels.env')" "staging" "pods carry env=staging"
assert_cmd "service app-svc created in exercise-14" kubectl -n exercise-14 get svc app-svc
waitfor 40 sh -c 'kubectl -n exercise-14 get deploy app -o jsonpath="{.status.availableReplicas}" | grep -qx 3'
assert_eq "$(kubectl -n exercise-14 get deploy app -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" "3" "3 pods running"
assert_eq "$(kubectl -n exercise-14 get pods -l env=staging --no-headers 2>/dev/null | wc -l)" "3" "3 pods match the env=staging selector"
done_or_die
