### Q1 — 8 points · Cluster Architecture

In namespace `ops`, a CI system must read pod logs but never exec into a pod or delete anything.

Create:

- ServiceAccount `ci-reader`
- ClusterRole `log-reader` granting `get` and `list` on `pods` and on `pods/log`
- A binding named `ci-log-access` granting `log-reader` to `ci-reader` **only within `ops`**

`ci-reader` must not be able to create `pods/exec` anywhere, and must not read pods in `data`.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
