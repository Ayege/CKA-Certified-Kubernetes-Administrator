#!/bin/bash
# Q5 sabotage. Do not read this file before attempting the question.
set -e
ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 node01 '
  cp /var/lib/kubelet/config.yaml /opt/kubelet-config.yaml.orig 2>/dev/null
  systemctl stop kubelet
  sed -i "s|^staticPodPath:.*|staticPodPath: /etc/kubernetes/manifests-typo|" /var/lib/kubelet/config.yaml
  sed -i "s|^  cacheTTL:.*|  cacheTTL: 0s\nauthentication-broken: true|" /var/lib/kubelet/config.yaml
  systemctl start kubelet' >/dev/null 2>&1 || true
touch /opt/.broke2
echo
echo "Something has gone wrong on a node. Find it."
