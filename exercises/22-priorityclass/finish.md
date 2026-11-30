## Done

Takeaways:

- A PriorityClass is cluster-scoped. Admission resolves `priorityClassName` into a number in
  `.spec.priority`. If that field is empty or `0`, the class name didn't resolve.
- Preemption means **eviction**. A higher-priority pod that cannot fit removes lower-priority pods,
  as long as its `preemptionPolicy` is `PreemptLowerPriority`.
- `preemptionPolicy: Never` stops a pod from evicting others, but it can still be evicted itself.
- `globalDefault: true` applies a class to every pod that doesn't name one, and only one class can
  set it.
- `system-cluster-critical` and `system-node-critical` already exist and outrank anything you
  create, so your workloads never preempt the control plane.

Fastest exam commands:

```plain
k create priorityclass NAME --value=1000 --preemption-policy=Never --description="..."
k get pods -o custom-columns=NAME:.metadata.name,PRIORITY:.spec.priority,CLASS:.spec.priorityClassName
k get events --sort-by=.lastTimestamp | grep -i preempt
```{{copy}}

### Docs

- [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/)
- [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
- [kubectl create priorityclass](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_create/kubectl_create_priorityclass/)
