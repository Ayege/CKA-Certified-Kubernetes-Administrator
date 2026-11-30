### Q4 — 7 points · Cluster Architecture

`node01` needs to come out of service for a hardware swap.

1. Evict everything evictable from `node01`, keeping DaemonSet pods and discarding emptyDir data
2. `node01` must end up unschedulable
3. The `resilient` deployment in the `default` namespace must still have all 3 replicas available
4. Then bring `node01` back into service and scale `resilient` to 5, with all 5 available

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
