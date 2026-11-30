## Done

**Takeaways**

- Generate, edit, apply: `k run ... $do > pod.yaml`, add what `run` cannot express, then `k apply -f`.
- `resources` lives under each container. Requests drive scheduling; limits are enforced at runtime.
- Use exact units: `Mi`/`Gi` for memory, `m` for millicores.
- `k label <obj> key=value` adds, `k label <obj> key-` removes, `--overwrite` changes an existing
  value. None of these restart the pod.
- Always pass `-n <namespace>`. A correct object in the wrong namespace scores zero.

**Fastest exam commands**

```plain
k run web -n <ns> --image=<img> --labels=a=b,c=d $do > pod.yaml
k label pod web -n <ns> key=value other-
k get pod web -n <ns> -o wide
```{{copy}}

**Docs**

- [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
- [Labels and Selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)
- [Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
- [kubectl Quick Reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/)
