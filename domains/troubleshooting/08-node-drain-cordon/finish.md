## Done

**Takeaways**

- `cordon` = no new pods. `drain` = cordon + evict. `uncordon` = schedulable again.
- Drain makes you acknowledge what it would destroy:
  - `--ignore-daemonsets`: DaemonSet pods would just come straight back, so skip them.
  - `--delete-emptydir-data`: you accept losing ephemeral scratch data.
  - `--force`: deletes bare pods with no controller. They do **not** come back.
- Drain uses the Eviction API, so a PodDisruptionBudget can make it wait. Read the message rather
  than retrying blindly.
- Uncordoning never moves pods back. Only new scheduling uses the node.

**Fast at exam time**

```plain
k drain NODE --ignore-daemonsets --delete-emptydir-data --force
k uncordon NODE
k get pods -A -o wide --field-selector spec.nodeName=NODE
```{{copy}}

**Docs**

- [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/)
- [Nodes — Manual node administration](https://kubernetes.io/docs/concepts/architecture/nodes/#manual-node-administration)
- [Taints and Tolerations](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/)
- [Disruptions (PodDisruptionBudgets)](https://kubernetes.io/docs/concepts/workloads/pods/disruptions/)
