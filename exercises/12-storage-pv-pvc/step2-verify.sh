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
waitfor 30 sh -c 'kubectl -n exercise-12 get pod storage-consumer-2 -o jsonpath="{.status.phase}" | grep -qx Running'
kubectl -n exercise-12 get pod storage-consumer-2 >/dev/null 2>&1 || need "pod storage-consumer-2 not found"
ok "second pod exists"
C=$(kubectl -n exercise-12 exec storage-consumer-2 -- ls /data 2>/dev/null)
[ -n "$C" ] && ok "data survived the pod replacement" || bad "/data is empty in the new pod — the volume did not carry over"
if kubectl -n exercise-12 get pvc my-pvc >/dev/null 2>&1; then
  bad "PVC my-pvc still exists — delete it to finish this step"
else
  ok "PVC deleted"
fi
waitfor 15 sh -c 'kubectl get pv my-pv -o jsonpath="{.status.phase}" | grep -qx Released'
PH=$(kubectl get pv my-pv -o jsonpath='{.status.phase}' 2>/dev/null)
case "$PH" in
  Released)  ok "PV is Released — Retain kept the data instead of recycling it" ;;
  Available) bad "PV is Available, which means the reclaim policy was not Retain" ;;
  "")        bad "PV my-pv is gone — with Retain it should still exist" ;;
  *)         bad "PV is '$PH', expected Released" ;;
esac
done_or_die
