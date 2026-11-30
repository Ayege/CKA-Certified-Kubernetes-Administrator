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
R=$(kubectl -n exercise-30 get cm tls-report -o json 2>/dev/null)
[ -z "$R" ] && need "ConfigMap exercise-30/tls-report not found — record your findings first"
assert_eq "$(echo "$R" | jq -r '.data.tls12 // ""')" "ok" "you recorded tls12=ok"
assert_eq "$(echo "$R" | jq -r '.data.tls13 // ""')" "ok" "you recorded tls13=ok"
echo "  independently verifying the handshakes..."
kubectl -n exercise-30 delete pod tls-verify --ignore-not-found >/dev/null 2>&1
for V in 1.2 1.3; do
  FLAG="-tls1_$(echo $V | cut -d. -f2)"
  OUT=$(kubectl -n exercise-30 run tls-verify --image=alpine/openssl --restart=Never --rm -i -- \
        s_client -connect secure-app:8443 $FLAG -brief </dev/null 2>&1)
  case "$OUT" in
    *"TLSv$V"*) ok "TLSv$V handshake succeeded" ;;
    *) bad "TLSv$V handshake failed — the service did not negotiate it" ;;
  esac
  kubectl -n exercise-30 delete pod tls-verify --ignore-not-found >/dev/null 2>&1
done
done_or_die
