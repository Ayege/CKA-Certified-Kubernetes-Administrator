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
START=$(cat /opt/.start-version 2>/dev/null)
CUR=$(kubectl get node controlplane -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null)
echo "  started at: ${START:-unknown}   now: ${CUR:-unknown}"
[ -z "$CUR" ] && need "cannot read controlplane version — is the API server up?"
if [ "$CUR" = "$START" ]; then
  bad "controlplane kubelet is still on $START — it has not been upgraded"
else
  ok "controlplane kubelet moved from $START to $CUR"
fi
KV=$(kubeadm version -o short 2>/dev/null)
[ "$KV" = "$START" ] && bad "kubeadm binary still at $START" || ok "kubeadm binary is now $KV"
waitfor 30 sh -c 'kubectl get node controlplane -o jsonpath="{range .status.conditions[?(@.type==\"Ready\")]}{.status}{end}" | grep -qx True'
assert_eq "$(kubectl get node controlplane -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}')" "True" "controlplane is Ready"
assert_cmd "API server still serving" kubectl get --raw=/readyz
assert_cmd "static control plane pods healthy" kubectl -n kube-system get pod -l component=kube-apiserver
done_or_die
