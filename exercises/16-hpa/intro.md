## 16 — Horizontal Pod Autoscaler

metrics-server is being installed in the background (with `--kubelet-insecure-tls`, which a real
cluster would not use). Wait until this returns numbers before you start:

```plain
k top nodes
```{{copy}}

The exam trap is the target type. In `autoscaling/v2`:

- `type: Utilization` + `averageUtilization: 50` — **percentage of the pod's CPU request**
- `type: AverageValue` + `averageValue: 500m` — an absolute amount

They are not interchangeable, and `Utilization` is meaningless without a CPU **request** on the
container. No request, no scaling, no error message.
