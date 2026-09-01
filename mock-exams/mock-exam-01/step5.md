### Q5 — 10 points

**Do this one last.**

Run this on the control plane. It will break the cluster:

```plain
bash /opt/break.sh
```{{exec}}

Then diagnose and repair it. When you are done, `kubectl get nodes` and `kubectl get pods -A` must
work and every node must be `Ready`.

No hints. This is the shape of the highest-value question on the real exam.
