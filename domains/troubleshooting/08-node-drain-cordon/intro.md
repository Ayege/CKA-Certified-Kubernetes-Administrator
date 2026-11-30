## 08 — Node Drain & Cordon

This cluster has two nodes: `controlplane` and `node01`. Every command in this scenario runs on
**controlplane**, the terminal you start in. You never need to `ssh node01`.

`kubectl cordon` stops **new** pods from being scheduled onto a node and leaves running pods alone.
`kubectl drain` cordons the node **and** evicts its pods so their controllers recreate them
elsewhere. They aren't interchangeable. When an exam question says "prepare the node for
maintenance", it means drain. When it says "no new pods", it means cordon.

**What you will do**

1. Cordon `node01`, then drain it without losing availability
2. Uncordon it and prove new pods land there again

The terminal waits until setup finishes. Setup pre-creates Deployment `resilient` (3 replicas of
`nginx:1.27`) in the `default` namespace, spread across both nodes.
