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
waitfor 25 sh -c 'kubectl -n exercise-02 get pod logger -o jsonpath="{.status.phase}" | grep -q Running'
P=$(kubectl -n exercise-02 get pod logger -o json 2>/dev/null)
[ -z "$P" ] && need "pod exercise-02/logger not found"
assert_eq "$(echo "$P" | jq -r '.status.phase')" "Running" "pod is Running"
assert_eq "$(echo "$P" | jq -r '[.spec.initContainers[]? | select(.name=="log-agent")] | length')" "1" "log-agent is an initContainer"
assert_eq "$(echo "$P" | jq -r '.spec.initContainers[] | select(.name=="log-agent") | .restartPolicy // "none"')" "Always" "log-agent has restartPolicy Always (native sidecar)"
assert_eq "$(echo "$P" | jq -r '[.spec.containers[] | select(.name=="app")] | length')" "1" "main container 'app' exists"
assert_ne "$(echo "$P" | jq -r '.spec.volumes[] | select(.name=="log-volume") | .emptyDir // "null"')" "null" "emptyDir volume log-volume"
MOUNTS=$(echo "$P" | jq -r '[(.spec.initContainers[],.spec.containers[]) | .volumeMounts[]? | select(.mountPath=="/var/log/app")] | length')
assert_ge "$MOUNTS" 2 "both containers mount the shared volume at /var/log/app"
assert_eq "$(echo "$P" | jq -r '[.status.initContainerStatuses[]? | select(.ready==true)] | length')" "1" "sidecar is ready"
sleep 5
L=$(kubectl -n exercise-02 logs logger -c log-agent --tail=20 2>/dev/null)
[ -n "$L" ] && ok "sidecar is streaming the shared log file" || bad "sidecar produced no log output — check tail -F vs -f"
done_or_die
