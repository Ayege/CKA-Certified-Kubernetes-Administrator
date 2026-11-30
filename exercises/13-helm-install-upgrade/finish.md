## Done

**Takeaways**

- A release is a named, versioned install of a chart. Its state lives in Secrets in the release's
  namespace, so always pass `-n`.
- `--set key=value` overrides chart values. `helm show values <chart>` lists the keys you can set.
- Every install, upgrade and rollback creates a new revision. A rollback is a **new, higher**
  revision, not a rewind.
- Undo Helm changes with Helm. Mixing in `kubectl rollout undo` leaves Helm's values out of sync.

**Fastest exam commands**

```plain
helm repo add <name> <url> && helm repo update
helm search repo <keyword>
helm install <rel> <repo/chart> -n <ns> --create-namespace --set k=v
helm upgrade <rel> <repo/chart> -n <ns> --set k=v
helm history <rel> -n <ns>
helm rollback <rel> <rev> -n <ns>
helm get values <rel> -n <ns>
helm uninstall <rel> -n <ns>
```{{copy}}

**Docs**

- [Using Helm](https://helm.sh/docs/intro/using_helm/)
- [helm install](https://helm.sh/docs/helm/helm_install/)
- [helm upgrade](https://helm.sh/docs/helm/helm_upgrade/)
- [helm rollback](https://helm.sh/docs/helm/helm_rollback/)
- [helm history](https://helm.sh/docs/helm/helm_history/)

In the exam, `helm <command> -h` is usually faster than any page.
