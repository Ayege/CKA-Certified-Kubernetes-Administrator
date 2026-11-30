### Q17 — 10 points · Troubleshooting

**Do this one last.**

Run this on the control plane. It simulates a cluster migration gone wrong:

```plain
bash /opt/break.sh
```{{exec}}

Before the migration, etcd ran externally. After it, the `kube-apiserver` on controlplane no longer
comes up. Fix it. When you are done, `kubectl get nodes` and `kubectl get pods -A` must work and every
node must be `Ready`.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
