## Done

Static pods cannot be applied, patched, or deleted through the API. Edit the file; the kubelet does
the rest, usually within 20 seconds.

This is also why the entire kubeadm control plane lives in `/etc/kubernetes/manifests` — it has to
be able to start before the API server exists.
