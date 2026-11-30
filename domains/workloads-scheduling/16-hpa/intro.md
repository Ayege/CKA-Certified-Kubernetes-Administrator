## 16 — Horizontal Pod Autoscaler

A HorizontalPodAutoscaler (HPA) watches a metric, usually CPU, and changes a Deployment's replica
count to keep that metric near a target. It reads the numbers from **metrics-server**, so if
metrics-server is missing, the HPA shows `<unknown>` and does nothing.

The exam trap is the target type in `autoscaling/v2`:

- `type: Utilization` + `averageUtilization: 50`: a **percentage of the pod's CPU request**
- `type: AverageValue` + `averageValue: 500m`: an absolute amount per pod

They are not interchangeable, and `Utilization` is meaningless without a CPU **request** on the
container. No request means no scaling, and no error message either.

**What you will do**

1. Create a Deployment with CPU requests/limits, a Service, and an HPA (1–5 replicas, 50% CPU)
2. Generate load and watch the HPA scale the Deployment up

The terminal waits until setup has finished. Setup installs metrics-server (with
`--kubelet-insecure-tls`, which a production cluster would not use) and creates namespace
`exercise-16`. Metrics can take another minute to appear. This should return numbers before you
start step 2:

```plain
k top nodes
```{{copy}}
