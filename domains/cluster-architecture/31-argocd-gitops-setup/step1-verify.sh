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
kubectl get ns argocd >/dev/null 2>&1 || need "namespace argocd does not exist"
ok "namespace argocd exists"
assert_cmd "Application CRD installed" kubectl get crd applications.argoproj.io
assert_cmd "AppProject CRD installed"  kubectl get crd appprojects.argoproj.io
echo "  waiting for the Argo CD control plane (this can take a few minutes)..."
waitfor 90 sh -c 'kubectl -n argocd get deploy argocd-server -o jsonpath="{.status.availableReplicas}" | grep -qE "^[1-9]"'
assert_ge "$(kubectl -n argocd get deploy argocd-server -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" 1 "argocd-server is available"
assert_ge "$(kubectl -n argocd get deploy argocd-repo-server -o jsonpath='{.status.availableReplicas}' 2>/dev/null)" 1 "argocd-repo-server is available"
assert_cmd "argocd-application-controller running" kubectl -n argocd get statefulset argocd-application-controller
assert_ge "$(kubectl -n argocd get pods --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)" 4 "Argo CD pods are Running"
done_or_die
