## Done

Takeaways:

- **Requests** decide scheduling, and **limits** decide runtime throttling and OOM kills. A Pending
  pod with `Insufficient cpu` or `Insufficient memory` is a requests problem.
- The scheduler compares requests with **allocatable** minus what is already requested. Actual
  usage (`k top`) doesn't matter. A node at 5% real CPU but 95% requested will refuse your pod.
- The "Allocated resources" block of `k describe node` is the fastest read of how much room is left.
- Read the event text: `Insufficient ...` is a capacity problem, while `didn't match node selector`
  or `had untolerated taint` is a placement problem. They need different fixes.
- Changing requests on a Deployment rolls out new pods. It doesn't resize the old ones.

Fastest exam commands:

```plain
k describe pod POD | grep -A5 Events
k describe nodes | grep -A8 "Allocated resources"
k set resources deploy NAME --requests=cpu=200m,memory=64Mi --limits=cpu=500m,memory=128Mi
```{{copy}}

### Docs

- [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
- [Assign CPU Resources to Containers and Pods](https://kubernetes.io/docs/tasks/configure-pod-container/assign-cpu-resource/)
- [Assign Memory Resources to Containers and Pods](https://kubernetes.io/docs/tasks/configure-pod-container/assign-memory-resource/)
- [Reserve Compute Resources for System Daemons](https://kubernetes.io/docs/tasks/administer-cluster/reserve-compute-resources/) (where allocatable comes from)
