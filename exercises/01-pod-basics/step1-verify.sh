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
kubectl get ns exercise-01 >/dev/null 2>&1 || need "namespace exercise-01 does not exist"
ok "namespace exercise-01 exists"
P=$(kubectl -n exercise-01 get pod web -o json 2>/dev/null)
[ -z "$P" ] && need "pod 'web' not found in exercise-01"
assert_eq "$(echo "$P" | jq -r '.status.phase')" "Running" "pod is Running"
assert_contains "$(echo "$P" | jq -r '.spec.containers[0].image')" "nginx:1.27" "image nginx:1.27"
assert_eq "$(echo "$P" | jq -r '.metadata.labels.app')" "web" "label app=web"
assert_eq "$(echo "$P" | jq -r '.metadata.labels.tier')" "frontend" "label tier=frontend"
R='.spec.containers[0].resources'
assert_eq "$(echo "$P" | jq -r "$R.requests.memory")" "64Mi"  "requests.memory=64Mi"
assert_eq "$(echo "$P" | jq -r "$R.requests.cpu")"    "100m"  "requests.cpu=100m"
assert_eq "$(echo "$P" | jq -r "$R.limits.memory")"   "128Mi" "limits.memory=128Mi"
assert_eq "$(echo "$P" | jq -r "$R.limits.cpu")"      "250m"  "limits.cpu=250m"
done_or_die
