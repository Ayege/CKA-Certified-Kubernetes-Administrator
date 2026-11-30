## Done

**Takeaways**

- Native sidecar = an `initContainers` entry with `restartPolicy: Always`. It starts first, runs
  alongside the app, and stops last.
- Containers share files through a volume (often `emptyDir`) mounted in each of them.
- Use `tail -F` for a file that may not exist yet; `tail -f` exits and crash-loops.
- `kubectl logs <pod> -c <container>` is required to read a specific container in a multi-container
  Pod. `--all-containers` shows them all.

**Fastest exam commands**

```plain
k run logger -n <ns> --image=busybox:1.36 $do > pod.yaml   # then add initContainers + volumes
k -n <ns> logs logger -c log-agent -f
k -n <ns> get pod logger -o jsonpath='{.status.initContainerStatuses[*].ready}'
```{{copy}}

**Docs**

- [Sidecar Containers](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/)
- [Init Containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/)
- [Volumes: emptyDir](https://kubernetes.io/docs/concepts/storage/volumes/#emptydir)
- [Logging Architecture](https://kubernetes.io/docs/concepts/cluster-administration/logging/)
