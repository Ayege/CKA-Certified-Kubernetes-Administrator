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
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=15 node01"
$SSH 'command -v dockerd >/dev/null 2>&1 || command -v docker >/dev/null 2>&1' \
  && ok "Docker is installed on node01" || bad "Docker is not installed on node01"
$SSH 'systemctl is-active --quiet docker' 2>/dev/null && ok "docker service is active" || bad "docker service is not running"
$SSH 'command -v cri-dockerd >/dev/null 2>&1 || test -x /usr/local/bin/cri-dockerd || test -x /usr/bin/cri-dockerd' 2>/dev/null \
  && ok "cri-dockerd binary present" || bad "cri-dockerd binary not found on node01"
$SSH 'systemctl is-active --quiet cri-docker.socket' 2>/dev/null \
  && ok "cri-docker.socket is active" || bad "cri-docker.socket is not active"
$SSH 'systemctl is-active --quiet cri-docker.service || systemctl is-active --quiet cri-docker' 2>/dev/null \
  && ok "cri-docker service is active" || bad "cri-docker service is not active"
$SSH 'test -S /run/cri-dockerd.sock' 2>/dev/null \
  && ok "socket exists at /run/cri-dockerd.sock" || bad "no socket at /run/cri-dockerd.sock"
$SSH 'crictl --runtime-endpoint unix:///run/cri-dockerd.sock version >/dev/null 2>&1' \
  && ok "crictl can talk to cri-dockerd" || bad "crictl cannot reach the cri-dockerd endpoint"
done_or_die
