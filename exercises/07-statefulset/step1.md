## Task

In namespace `exercise-07`:

1. A **headless** Service `mysql` (clusterIP `None`) on port 80, selecting `app=mysql`
2. A StatefulSet `mysql` with 3 replicas of `nginx:1.28`, `serviceName: mysql`, labels `app=mysql`,
   and a `volumeClaimTemplate` named `data` requesting 100Mi `ReadWriteOnce`, mounted at `/data`

Watch them come up: `mysql-0`, then `mysql-1`, then `mysql-2`. Never in parallel.

<details><summary>Solution</summary>

```plain
k create ns exercise-07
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

</details>
