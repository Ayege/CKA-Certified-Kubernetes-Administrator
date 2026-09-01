#!/bin/bash
# Q5 sabotage. Do not read this file before attempting the question.
set -e
M=/etc/kubernetes/manifests/kube-apiserver.yaml
mkdir -p /opt/.scenario
cp "$M" /opt/.scenario/kube-apiserver.yaml.orig
sed -i 's|--etcd-servers=\S*|--etcd-servers=https://10.31.4.9:2381|' "$M"
systemctl restart kubelet >/dev/null 2>&1 || true
touch /opt/.broke
echo
echo "The cluster is now broken. Good luck."
echo "kubectl will stop responding within about 20 seconds."
