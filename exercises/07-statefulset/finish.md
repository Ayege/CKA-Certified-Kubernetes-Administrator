## Done

**Takeaways**

- A StatefulSet gives each replica a stable name (`<sts>-<ordinal>`), ordered start-up, and its own
  PVC (`<template>-<sts>-<ordinal>`).
- The governing Service must be **headless** (`clusterIP: None`). That's what makes
  `<pod>.<service>.<ns>.svc.cluster.local` resolve.
- Scaling down or deleting the StatefulSet **never** deletes PVCs. Reclaiming storage is a manual
  `k delete pvc`.
- A recreated pod gets the same name and reattaches to the same PVC.

**Fast at exam time**

```plain
k create deploy NAME --image=IMG --replicas=3 $do > sts.yaml   # change kind, drop strategy, add serviceName + volumeClaimTemplates
k create svc clusterip NAME --clusterip=None --tcp=80 $do       # headless Service skeleton
```{{copy}}

**Docs**

- [StatefulSets](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/)
- [StatefulSet Basics (tutorial)](https://kubernetes.io/docs/tutorials/stateful-application/basic-stateful-set/)
- [Headless Services](https://kubernetes.io/docs/concepts/services-networking/service/#headless-services)
- [DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
- [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
