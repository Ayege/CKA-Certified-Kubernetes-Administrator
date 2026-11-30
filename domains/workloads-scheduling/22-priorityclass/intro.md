## 22 — PriorityClass & Preemption

A **PriorityClass** is a cluster-scoped object that maps a name to a number. A pod names a class in
`priorityClassName`, admission copies the number into the pod's `.spec.priority`, and the scheduler
uses it: higher `value` wins.

`preemptionPolicy` decides what a pod does when it cannot fit anywhere:

- `PreemptLowerPriority` (default): evict lower-priority pods to make room
- `Never`: wait in Pending, never evict anyone (it still queues ahead of lower-priority pods)

Preemption is not a scheduling preference. It is **eviction**: a Running pod is terminated so that
another pod can start. The second step makes that happen for real.

### What you will do

1. Create a high and a low PriorityClass and one pod using each.
2. Fill the node with a low-priority pod, then schedule a high-priority pod that only fits if the
   first one is evicted.

The terminal waits until setup finishes. The control-plane taint is removed so pods schedule on
this single node. Everything goes in the `default` namespace.
