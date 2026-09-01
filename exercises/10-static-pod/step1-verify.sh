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
waitfor 25 kubectl get pod static-web-node01
P=$(kubectl get pod static-web-node01 -o json 2>/dev/null)
[ -z "$P" ] && need "pod 'static-web-node01' not found. Static pods get the node name appended — check 'k get pods -o wide'."
ok "mirror pod static-web-node01 is registered"
assert_eq "$(echo "$P" | jq -r '.spec.nodeName')" "node01" "running on node01"
assert_contains "$(echo "$P" | jq -r '.spec.containers[0].image')" "nginx:1.27" "image nginx:1.27"
assert_eq "$(echo "$P" | jq -r '.spec.containers[0].ports[0].containerPort')" "80" "containerPort 80"
assert_eq "$(echo "$P" | jq -r '.metadata.ownerReferences[0].kind // "none"')" "Node" "owned by the Node — a genuine static pod"
assert_eq "$(echo "$P" | jq -r '.status.phase')" "Running" "pod is Running"
done_or_die
