#!/bin/bash
# Blocks the terminal until background.sh has finished seeding the scenario.
# Generated from tools/lib/foreground.sh — edit there, then run tools/sync.py.
echo "Setting up your scenario (cluster, namespaces, workloads). This can take 1-4 minutes..."
SECS=0
while [ ! -f /tmp/scenario-ready ]; do
  sleep 2; SECS=$((SECS+2))
  printf '\r  still preparing... %ss ' "$SECS"
done
echo
if [ -s /tmp/scenario-failed ]; then
  echo "WARNING: part of the setup did not complete:"
  sed 's/^/  - /' /tmp/scenario-failed
  echo "Setup log: /var/log/scenario-setup.log  (restart the scenario if the task cannot start)"
fi
[ -f /opt/.exam-length ] && date +%s > /opt/.exam-start
source /root/.bashrc >/dev/null 2>&1
echo "Ready. Start the task."
