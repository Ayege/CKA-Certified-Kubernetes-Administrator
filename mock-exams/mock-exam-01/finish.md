## Results and worked solutions

Your report is in the terminal (`cat /opt/.exam/report.txt`). The table shows how the 40 points
map to the CKA curriculum domains:

| Q | Domain | Points |
|---|---|---|
| 1 | Cluster Architecture (RBAC) | 8 |
| 2 | Workloads & Scheduling | 7 |
| 3 | Services & Networking | 9 |
| 4 | Storage | 6 |
| 5 | Troubleshooting | 10 |
| | **Total** (pass at 66%) | **40** |

Write down two numbers: your score, and how many minutes you spent on your worst question. The
second usually explains the first. Below 27? Don't retry straight away. Redo the exercises for the
domain you lost most on, untimed, and come back in two days.

<details><summary>Q1 — RBAC solution</summary>

```plain
k -n ops create sa ci-reader
k create clusterrole log-reader --verb=get,list --resource=pods,pods/log
k -n ops create rolebinding ci-log-access --clusterrole=log-reader --serviceaccount=ops:ci-reader
k auth can-i get pods/log -n ops  --as=system:serviceaccount:ops:ci-reader   # yes
k auth can-i get pods/log -n data --as=system:serviceaccount:ops:ci-reader   # no
```

**Why:** a ClusterRole is only a set of permissions; the *binding* decides where they apply. A
**RoleBinding** to a ClusterRole grants those permissions in that one namespace. A
ClusterRoleBinding would grant them in every namespace, which is what the `data` check catches.
`pods/log` is a subresource and must be listed explicitly; `pods` alone does not cover it.

**Docs:** [Using RBAC Authorization](https://kubernetes.io/docs/reference/access-authn-authz/rbac/) ·
[kubectl auth can-i](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_auth/kubectl_auth_can-i/)

</details>

<details><summary>Q2 — Scheduling solution</summary>

```plain
k label node node01 workload=batch
k taint node node01 batch=true:NoSchedule
k -n ops create deploy nightly --image=busybox:1.36 --replicas=2 $do -- sleep 3600 > q2.yaml
# add under spec.template.spec:
#   nodeSelector: {workload: batch}
#   tolerations:
#   - {key: batch, operator: Equal, value: "true", effect: NoSchedule}
k apply -f q2.yaml
k -n ops get pods -o wide
```

**Why:** a toleration only *allows* a pod onto a tainted node, it never *attracts* it there. The
nodeSelector (or required node affinity) is what pins the pods. You need both: without the
selector the pods could land on controlplane, and without the toleration they stay Pending.

**Docs:** [Taints and Tolerations](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/) ·
[Assigning Pods to Nodes](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/)

</details>

<details><summary>Q3 — NetworkPolicy solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny-ingress, namespace: data}
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: cache-lockdown, namespace: data}
spec:
  podSelector:
    matchLabels: {app: cache}
  policyTypes: [Ingress]
  ingress:
  - from:
    - namespaceSelector:
        matchLabels: {name: edge}
    ports:
    - {protocol: TCP, port: 6379}
EOF
```

**Why:** policies are additive allow-lists. Once any policy selects a pod, only traffic that some
policy allows gets in. `default-deny-ingress` selects every pod and allows nothing;
`cache-lockdown` opens exactly one hole. `kubernetes.io/metadata.name: edge` works as the selector
too, since every namespace gets that label automatically.

**Trap:** writing `- namespaceSelector` and `- podSelector` as *two* list items means "from edge
OR from any pod here". One item containing both means AND.

**Docs:** [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)

</details>

<details><summary>Q4 — Storage solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: exam-local
  annotations: {storageclass.kubernetes.io/is-default-class: "true"}
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolume
metadata: {name: exam-pv}
spec:
  capacity: {storage: 2Gi}
  accessModes: [ReadWriteOnce]
  storageClassName: exam-local
  local: {path: /mnt/exam-pv}
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - {key: kubernetes.io/hostname, operator: In, values: [controlplane]}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: exam-pvc, namespace: data}
spec:
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 2Gi}}
---
apiVersion: v1
kind: Pod
metadata: {name: writer, namespace: data}
spec:
  containers:
  - name: writer
    image: busybox:1.36
    command: [sleep, "3600"]
    volumeMounts: [{name: data, mountPath: /srv}]
  volumes:
  - name: data
    persistentVolumeClaim: {claimName: exam-pvc}
EOF
k -n data get pvc exam-pvc -w
```

**Why:** a PVC that omits `storageClassName` gets the **default** class written in at creation, so
the StorageClass must be marked default *before* you create the PVC. With `WaitForFirstConsumer`
the PVC stays `Pending` until the pod is scheduled, which is expected, not a fault. A `local` PV
**requires** `nodeAffinity`. If another class (for example `local-path`) is also default, remove
its annotation, or the PVC may pick the wrong one.

**Docs:** [Storage Classes](https://kubernetes.io/docs/concepts/storage/storage-classes/) ·
[Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/) ·
[Change the default StorageClass](https://kubernetes.io/docs/tasks/administer-cluster/change-default-storage-class/)

</details>

<details><summary>Q5 — Troubleshooting solution</summary>

```plain
k get nodes                                   # connection refused / timeouts
crictl ps -a | grep kube-apiserver            # Exited, restarting
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
#   ... dial tcp 10.31.4.9:2381: connect: ... (etcd unreachable)
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
grep -E 'listen-client-urls|advertise-client-urls' /etc/kubernetes/manifests/etcd.yaml
vim /etc/kubernetes/manifests/kube-apiserver.yaml   # --etcd-servers=https://127.0.0.1:2379
watch crictl ps                               # wait for kube-apiserver Running
k get nodes && k get pods -A
```

**Why:** the API server is a static pod. The kubelet restarts it whenever the manifest changes,
but if it can't reach etcd it exits, so `kubectl` is useless. The method is the scored skill:
`crictl` shows the container is crash-looping, its logs name the bad endpoint, and `etcd.yaml`
tells you the real one (port **2379** is clients, 2380 is peers).

**Docs:** [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/) ·
[Debugging with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/) ·
[Operating etcd clusters](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)

</details>
