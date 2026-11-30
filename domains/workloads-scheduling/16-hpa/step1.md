## Task

A CPU-heavy service needs to scale out automatically under load. Everything goes in namespace
`exercise-16`, which already exists.

1. Deployment `load-app`: image `registry.k8s.io/hpa-example`, `1` replica, container port `80`,
   CPU request `50m`, CPU limit `100m`
2. ClusterIP Service `load-svc` on port `80`, selecting the `load-app` pods
3. An HPA targeting Deployment `load-app`: min `1`, max `5`, CPU target
   **`type: Utilization`, `averageUtilization: 50`**

<details><summary>What the checker verifies</summary>

- Namespace `exercise-16` exists and Deployment `load-app` is found in it
- The container's CPU request is `50m`
- The container's CPU limit is `100m`
- Service `load-svc` exposes port `80`
- An HPA exists whose `scaleTargetRef.name` is `load-app`
- `minReplicas` is `1` and `maxReplicas` is `5`
- `scaleTargetRef.kind` is `Deployment`
- The metric is `cpu` with target type `Utilization` (not `AverageValue`) and
  `averageUtilization: 50`
- (info only) Whether metrics-server is already serving pod metrics

</details>

<details><summary>Hint</summary>

`kubectl run`/`create deployment` cannot set resources, so generate YAML with
`k create deployment ... $do`, add `resources:` and apply it. Then `k expose` makes the Service, and
`k autoscale deploy load-app --min=1 --max=5 --cpu-percent=50` produces exactly the right HPA shape.
Docs: [Horizontal Pod Autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/),
[HorizontalPodAutoscaler Walkthrough](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/).

</details>

<details><summary>Solution</summary>

```plain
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

**Why this works**

- The CPU **request** (`50m`) is the denominator for `Utilization`: 50% means "scale up when pods
  average more than 25m of CPU".
- The **limit** (`100m`) caps each pod, so load spreads across replicas instead of one pod
  absorbing it.
- `k autoscale ... --cpu-percent=50` creates an `autoscaling/v2` HPA with a `Resource` metric:
  `name: cpu`, `target.type: Utilization`, `averageUtilization: 50`.
- `k expose` copies the Deployment's selector (`app=load-app`) into the Service.

**Common mistakes**

- No CPU request on the container: the HPA shows `<unknown>/50%` forever, and nothing tells you why.
- Writing `type: AverageValue` with `averageValue: 50m` when the question says percentage. It is a
  different metric and is graded as wrong.
- Putting the HPA in the wrong namespace, or a typo in `scaleTargetRef.name`: the HPA reports
  `FailedGetScale` in `k describe hpa`.
- Panicking at `<unknown>` in the first minute: metrics-server needs one or two scrapes first.

**Check it yourself**

```plain
k -n exercise-16 get deploy load-app -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}'
k -n exercise-16 get hpa load-app -o yaml | grep -A6 'metrics:'
k -n exercise-16 get hpa
```{{exec}}

</details>
