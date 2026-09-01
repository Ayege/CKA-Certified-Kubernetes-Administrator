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
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 node01"
if $SSH 'grep -q ":6553" /etc/kubernetes/kubelet.conf' 2>/dev/null; then
  bad "kubelet.conf on node01 still points at port 6553"
else
  ok "kubelet.conf no longer references the wrong port"
fi
$SSH 'grep -q ":6443" /etc/kubernetes/kubelet.conf' 2>/dev/null \
  && ok "kubelet.conf points at the API server on 6443" \
  || bad "no :6443 server entry in kubelet.conf"
$SSH 'systemctl is-active --quiet kubelet' 2>/dev/null \
  && ok "kubelet service is active on node01" || bad "kubelet is not running on node01"
echo "  waiting for node01 to report Ready..."
waitfor 40 sh -c 'kubectl get node node01 -o jsonpath="{range .status.conditions[?(@.type==\"Ready\")]}{.status}{end}" | grep -qx True'
assert_eq "$(kubectl get node node01 -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null)" "True" "node01 is Ready"
assert_ge "$(kubectl get nodes --no-headers 2>/dev/null | grep -v '^node01' | grep -cw Ready)" 1 "control plane still healthy"
assert_cmd "workloads can schedule" kubectl get pods -A
done_or_die
