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
M=/etc/kubernetes/manifests/kube-apiserver.yaml
[ -f "$M" ] || need "$M is missing. The API server is a static pod — that file must exist."
CUR=$(grep -oP '(?<=--etcd-servers=)\S+' "$M" | tr -d '[:space:]')
LISTEN=$(grep -oP '(?<=--listen-client-urls=)\S+' /etc/kubernetes/manifests/etcd.yaml | tr -d '[:space:]')
echo "  etcd-servers now: ${CUR:-<none>}"
case "$CUR" in
  *2381*|*10.31.4.9*) bad "the bogus endpoint is still there" ;;
  *:2380*)            bad "2380 is etcd's peer port, not the client port" ;;
  https://*:2379*)    ok  "etcd endpoint uses the client port 2379 over https" ;;
  *)                  bad "etcd-servers does not look like a valid client endpoint" ;;
esac
BADEP=""
IFS=',' read -ra EPS <<< "$CUR"
for ep in "${EPS[@]}"; do
  case "$LISTEN" in *"$ep"*) : ;; *) BADEP="$BADEP $ep" ;; esac
done
[ -z "$BADEP" ] && ok "endpoint matches etcd's --listen-client-urls" \
                || bad "not served by etcd:$BADEP (etcd listens on $LISTEN)"
echo "  waiting for the API server to come back..."
waitfor 45 kubectl get --raw=/readyz
assert_cmd "API server answers /readyz" kubectl get --raw=/readyz
assert_cmd "kubectl get nodes works" kubectl get nodes
assert_cmd "kubectl get pods -A works" kubectl get pods -A
assert_ge "$(kubectl get nodes --no-headers 2>/dev/null | grep -cw Ready)" 1 "at least one node Ready"
assert_cmd "etcd static pod healthy" kubectl -n kube-system get pod -l component=etcd
done_or_die
