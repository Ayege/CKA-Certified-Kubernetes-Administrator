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
[ -f /root/guestbook-app.yaml ] && ok "manifest saved at /root/guestbook-app.yaml" \
                                || bad "/root/guestbook-app.yaml not found"
A=$(kubectl -n argocd get application guestbook -o json 2>/dev/null)
[ -z "$A" ] && need "Application argocd/guestbook not found"
assert_eq "$(echo "$A" | jq -r '.spec.project')" "default" "project is default"
assert_contains "$(echo "$A" | jq -r '.spec.source.repoURL')" "argocd-example-apps" "repoURL points at argocd-example-apps"
assert_eq "$(echo "$A" | jq -r '.spec.source.path')" "guestbook" "source path is guestbook"
assert_eq "$(echo "$A" | jq -r '.spec.source.targetRevision')" "HEAD" "targetRevision HEAD"
assert_eq "$(echo "$A" | jq -r '.spec.destination.server')" "https://kubernetes.default.svc" "destination is the in-cluster API"
assert_eq "$(echo "$A" | jq -r '.spec.destination.namespace')" "guestbook" "destination namespace guestbook"
assert_eq "$(echo "$A" | jq -r '.spec.syncPolicy.automated.prune')" "true" "automated sync prunes"
assert_eq "$(echo "$A" | jq -r '.spec.syncPolicy.automated.selfHeal')" "true" "automated sync self-heals"
assert_contains "$(echo "$A" | jq -r '(.spec.syncPolicy.syncOptions // []) | join(",")')" "CreateNamespace=true" "CreateNamespace sync option set"
echo "  waiting for the first sync..."
waitfor 60 sh -c 'kubectl -n argocd get application guestbook -o jsonpath="{.status.sync.status}" | grep -qx Synced'
S=$(kubectl -n argocd get application guestbook -o jsonpath='{.status.sync.status}' 2>/dev/null)
H=$(kubectl -n argocd get application guestbook -o jsonpath='{.status.health.status}' 2>/dev/null)
echo "  sync=$S health=$H"
[ "$S" = "Synced" ] && ok "application reports Synced" \
  || echo "  [info] sync status is '$S' — needs outbound access to github.com; the spec above is what is graded"
done_or_die
