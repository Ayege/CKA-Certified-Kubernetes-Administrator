## Done

**Takeaways**

- Only changes to the pod template (image, env, labels in the template) create a revision. Scaling
  and strategy changes do not.
- `maxUnavailable: 0` + `maxSurge: 1` is the zero-downtime setting: a bad image stalls the rollout
  instead of taking the app down.
- `rollout undo` alone goes back one revision. When a question names a target state, use
  `--to-revision=<n>` and confirm the image with `rollout history --revision=<n>` first.
- `rollout status` blocks forever on a failed rollout. If it has not converged in about 30 seconds,
  stop it and inspect the pods.

**Fastest exam commands**

```plain
k -n <ns> set image deploy/<name> <container>=<image>
k -n <ns> rollout history deploy/<name> --revision=<n>
k -n <ns> rollout undo deploy/<name> --to-revision=<n>
```{{copy}}

**Docs**

- [Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [Rolling Back a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment)
- [Rolling Update Deployment (maxSurge / maxUnavailable)](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-update-deployment)
- [Performing a Rolling Update (tutorial)](https://kubernetes.io/docs/tutorials/kubernetes-basics/update/update-intro/)
