## Task

In namespace `exercise-16`:

1. Deployment `load-app` — image `registry.k8s.io/hpa-example`, 1 replica, CPU request `50m`,
   CPU limit `100m`
2. ClusterIP Service `load-svc` on port 80
3. HPA targeting `load-app`: min 1, max 5, **`type: Utilization`, `averageUtilization: 50`**

<details><summary>Hint</summary>

`k autoscale deploy load-app --min=1 --max=5 --cpu-percent=50` produces exactly the right shape.
Confirm with `k get hpa load-app -o yaml`.

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-16
cat <<'EOF' | k apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: {name: load-app, namespace: exercise-16}
spec:
  replicas: 1
  selector:
    matchLabels: {app: load-app}
  template:
    metadata:
      labels: {app: load-app}
    spec:
      containers:
      - name: app
        image: registry.k8s.io/hpa-example
        ports: [{containerPort: 80}]
        resources:
          requests: {cpu: 50m}
          limits:   {cpu: 100m}
EOF
k -n exercise-16 expose deployment load-app --name=load-svc --port=80
k -n exercise-16 autoscale deployment load-app --min=1 --max=5 --cpu-percent=50
k -n exercise-16 get hpa
```{{exec}}

</details>
