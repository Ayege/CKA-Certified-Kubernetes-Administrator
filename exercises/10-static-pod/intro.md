## 10 — Static Pod

Static pods are owned by the **kubelet**, not the API server. The API server only shows a read-only
*mirror* pod, and its name has the node name appended.

That single fact generates the whole exercise: you create it with a file, you delete it with a file,
and `kubectl delete` in between is theatre.

The kubelet's directory is set by `staticPodPath` in `/var/lib/kubelet/config.yaml`.
