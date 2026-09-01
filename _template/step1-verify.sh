#!/bin/bash
export KUBECONFIG=${KUBECONFIG:-/root/.kube/config}
FAILED=0
ok()  { echo "  [PASS] $1"; }
bad() { echo "  [FAIL] $1"; FAILED=1; }
need(){ echo "  [FAIL] $1"; exit 1; }
assert_eq() { if [ "$1" = "$2" ]; then ok "$3"; else bad "$3 (got '$1', want '$2')"; fi; }

assert_eq "$(kubectl get nodes --no-headers | grep -cw Ready)" "1" "example check"

if [ "$FAILED" -eq 0 ]; then echo; echo "All checks passed."; exit 0
else echo; echo "Some checks failed. Fix them and press Check again."; exit 1; fi
