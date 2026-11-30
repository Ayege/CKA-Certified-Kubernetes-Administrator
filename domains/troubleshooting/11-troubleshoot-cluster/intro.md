## 11 — Troubleshoot Cluster

**Wait about 60 seconds**, then run `k get nodes`. Begin when `node01` shows `NotReady`.

This one is deliberately unkind: `systemctl restart kubelet` on node01 will succeed. The service
will report `active (running)`. The node will still be `NotReady`.

When a restart "works" but the symptom persists, the process started and is failing at its job.
Read its logs, not its status.

```plain
ssh node01
```{{exec}}
