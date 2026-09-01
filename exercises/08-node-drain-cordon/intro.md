## 08 — Node Drain & Cordon

Two nodes: `controlplane` and `node01`.

`cordon` stops **new** scheduling. `drain` cordons **and evicts**. They are not interchangeable, and
a question that says "prepare the node for maintenance" wants the second one.

A deployment `resilient` with 3 replicas is already running.
