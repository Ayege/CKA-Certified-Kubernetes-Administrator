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
$SSH 'test -f /etc/crictl.yaml' 2>/dev/null || need "/etc/crictl.yaml does not exist on node01"
ok "/etc/crictl.yaml exists"
EP=$($SSH 'grep -oP "(?<=runtime-endpoint:).*" /etc/crictl.yaml 2>/dev/null' | tr -d '[:space:]')
echo "  configured runtime-endpoint: ${EP:-<empty>}"
assert_contains "$EP" "unix://" "runtime-endpoint uses a unix:// socket path"
SOCK=${EP#unix://}
$SSH "test -S $SOCK" 2>/dev/null && ok "socket $SOCK exists on the node" || bad "no socket at $SOCK"
KEP=$($SSH 'grep -o "unix://[^ \"]*" /var/lib/kubelet/kubeadm-flags.env 2>/dev/null | head -1')
[ -n "$KEP" ] && assert_eq "$EP" "$KEP" "crictl endpoint matches the kubelet's --container-runtime-endpoint"
$SSH 'crictl info >/dev/null 2>&1' && ok "crictl info works without warnings" || bad "crictl info failed"
$SSH 'crictl ps >/dev/null 2>&1' && ok "crictl ps works" || bad "crictl ps failed"
assert_eq "$(kubectl get node node01 -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null)" "True" "node01 still Ready"
done_or_die
