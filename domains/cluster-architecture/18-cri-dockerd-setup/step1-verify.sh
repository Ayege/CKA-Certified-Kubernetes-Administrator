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
$SSH 'lsmod | grep -q "^overlay"' 2>/dev/null && ok "overlay module loaded" || bad "overlay module not loaded on node01"
$SSH 'lsmod | grep -q "^br_netfilter"' 2>/dev/null && ok "br_netfilter module loaded" || bad "br_netfilter module not loaded on node01"
$SSH 'test -f /etc/modules-load.d/k8s.conf' 2>/dev/null && ok "/etc/modules-load.d/k8s.conf exists" || bad "modules will not load on boot — /etc/modules-load.d/k8s.conf missing"
M=$($SSH 'cat /etc/modules-load.d/k8s.conf 2>/dev/null')
assert_contains "$M" "overlay" "overlay listed for boot"
assert_contains "$M" "br_netfilter" "br_netfilter listed for boot"
for k in net.bridge.bridge-nf-call-iptables net.bridge.bridge-nf-call-ip6tables net.ipv4.ip_forward; do
  V=$($SSH "sysctl -n $k 2>/dev/null" | tr -d '[:space:]')
  assert_eq "$V" "1" "$k = 1"
done
$SSH 'test -f /etc/sysctl.d/k8s.conf' 2>/dev/null && ok "sysctls persisted in /etc/sysctl.d/k8s.conf" || bad "sysctls not persisted — they will be lost on reboot"
done_or_die
