## Done

Reading the outcome: `k get pods -o custom-columns=NAME:.metadata.name,PRIORITY:.spec.priority` shows
the resolved numbers. `.spec.priority` is populated by admission from the class — if it is empty,
the `priorityClassName` did not resolve and your pod is running at priority 0.

Two facts worth keeping:

- `globalDefault: true` on a PriorityClass applies it to every pod that does not name one. There can
  only be one.
- The `system-cluster-critical` and `system-node-critical` classes already exist and sit above
  anything you will create. That is deliberate — your workload should never preempt the control plane.
