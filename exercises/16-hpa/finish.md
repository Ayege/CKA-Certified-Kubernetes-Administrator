## Done

**Takeaways**

- An HPA needs three things: metrics-server, a CPU **request** on the target's containers, and a
  correct `scaleTargetRef`.
- `Utilization` is a percentage of the request. `AverageValue` is an absolute quantity. Read the
  question carefully to pick the right one.
- Scale-up is fast. Scale-down is deliberately slow (a 5-minute stabilisation window by default), so
  replica counts don't flap.

Debugging `<unknown>` in the TARGETS column, in order:

1. Is metrics-server running and healthy? `k top pods` is the fast check.
2. Does the container have a CPU **request**?
3. Right namespace, right `scaleTargetRef.name`? `k describe hpa` shows the events.

**Fastest exam commands**

```plain
k autoscale deploy <name> --min=1 --max=5 --cpu-percent=50
k get hpa -w
k describe hpa <name>
k top pods
```{{copy}}

**Docs**

- [Horizontal Pod Autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
- [HorizontalPodAutoscaler Walkthrough](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/)
- [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
