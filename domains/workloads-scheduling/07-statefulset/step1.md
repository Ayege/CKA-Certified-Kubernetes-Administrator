## Task

You are deploying a database-style workload where every replica needs a stable network identity
and its own disk. Everything goes in namespace `exercise-07`, which already exists.

1. A **headless** Service `mysql`: `clusterIP: None`, port `80`, selector `app=mysql`
2. A StatefulSet `mysql`:
   - `replicas: 3`, image `nginx:1.28`
   - `serviceName: mysql` (the headless Service above)
   - pod label `app=mysql`
   - a `volumeClaimTemplates` entry named `data`, requesting `100Mi` with access mode
     `ReadWriteOnce`, mounted in the container at `/data`. Leave `storageClassName` unset so the
     default class (`local-path`) is used.

Watch the pods start: `mysql-0`, then `mysql-1`, then `mysql-2`, one at a time.

<details><summary>What the checker verifies</summary>

- Service `exercise-07/mysql` exists and has `clusterIP: None`
- StatefulSet `exercise-07/mysql` exists with `serviceName: mysql`
- It asks for 3 replicas and all 3 are Ready (the checker waits up to about 2 minutes)
- Its first `volumeClaimTemplate` is named `data`
- Pods `mysql-0`, `mysql-1` and `mysql-2` exist
- Exactly 3 PVCs named `data-mysql-*` are `Bound`

</details>

<details><summary>Hint</summary>

There is no `kubectl create statefulset`. Generate a Deployment with
`k create deploy mysql --image=nginx:1.28 --replicas=3 $do`, change `kind` to `StatefulSet`, delete
`strategy` and `status`, then add `serviceName` and `volumeClaimTemplates`.
`k explain sts.spec.volumeClaimTemplates` lists the fields.

Docs: [StatefulSets — Components](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/#components)
has a complete example with a headless Service.
[Headless Services](https://kubernetes.io/docs/concepts/services-networking/service/#headless-services).

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Service
metadata: {name: mysql, namespace: exercise-07}
spec:
  clusterIP: None
  selector: {app: mysql}
  ports: [{port: 80}]
---
apiVersion: apps/v1
kind: StatefulSet
metadata: {name: mysql, namespace: exercise-07}
spec:
  serviceName: mysql
  replicas: 3
  selector:
    matchLabels: {app: mysql}
  template:
    metadata:
      labels: {app: mysql}
    spec:
      containers:
      - name: web
        image: nginx:1.28
        volumeMounts: [{name: data, mountPath: /data}]
  volumeClaimTemplates:
  - metadata: {name: data}
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests: {storage: 100Mi}
EOF
k -n exercise-07 get pods -w
```{{exec}}

Press `Ctrl+C` to stop watching once all three are `Running`.

**Why this works**

- `clusterIP: None` makes the Service headless. Instead of one virtual IP, DNS returns one record
  per pod, so each replica is reachable as `mysql-0.mysql.exercise-07.svc.cluster.local`.
- `serviceName: mysql` tells the StatefulSet which Service owns those per-pod DNS names.
- The volumeMount name `data` matches the template name `data`. The controller creates one PVC per
  pod, named `<template>-<pod>`: `data-mysql-0`, `data-mysql-1`, `data-mysql-2`.
- The default `podManagementPolicy: OrderedReady` is why the pods start one at a time, each
  waiting for the previous one to be Ready.

**Common mistakes**

- Forgetting `clusterIP: None`. The Service still works, but per-pod DNS doesn't and the
  checker fails.
- The volumeMount name doesn't match the template name. The API rejects the StatefulSet with
  `volumeMounts[0].name: Not found: "data"`.
- `selector.matchLabels` doesn't match the template labels. The API rejects it with
  `selector does not match template labels`.
- Setting a `storageClassName` that doesn't exist. The PVCs stay `Pending`, `mysql-0` never
  starts, and so neither do the others.

**Check it yourself**

```plain
k -n exercise-07 get sts,pods,pvc
k -n exercise-07 get svc mysql -o jsonpath='{.spec.clusterIP}{"\n"}'
k -n exercise-07 run dns --rm -it --image=busybox:1.36 --restart=Never -- nslookup mysql-0.mysql
```{{exec}}

</details>
