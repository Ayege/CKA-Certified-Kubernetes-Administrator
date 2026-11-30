### Q3 — 9 points · ServiceAccount, Role and RoleBinding from a log error

Pod `log-collector` in namespace `q3` is failing with authorization errors. Read its logs to see
what it's missing:

```plain
kubectl -n q3 logs log-collector
```{{exec}}

1. Create a ServiceAccount `log-sa` in namespace `q3`
2. Create a Role `log-role` granting `get`, `list` and `watch` on `pods`, and nothing more
3. Create a RoleBinding `log-rb` that binds `log-role` to `log-sa`
4. Make Pod `log-collector` run as `log-sa`. It must end up `Running`.

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
