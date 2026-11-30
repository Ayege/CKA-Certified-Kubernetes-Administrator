## Done

**Takeaways**

- Changing a ConfigMap does not restart anything. What reaches the process depends on how the
  ConfigMap is injected:

| how config is injected | does a ConfigMap edit reach the process? |
|---|---|
| `env` / `envFrom` | **no**: env vars are frozen at pod start |
| `volumeMounts` | the *file* updates (after up to about a minute), but the process must reload |
| `subPath` mount | **no**: subPath mounts never update |

- `kubectl rollout restart deploy/<name>` fixes all three cases. It is the fastest safe restart in
  kubectl and keeps rollout history.
- Test TLS with a forced version (`openssl s_client -tls1_2`). Default negotiation only proves the
  highest version works.
- Test from inside the cluster with a throwaway pod (`k run ... --rm -i`), so DNS, the Service and
  ports are all on the path.

**Fastest exam-time commands**

```plain
k -n <ns> edit cm <name>
k -n <ns> rollout restart deploy/<name> && k -n <ns> rollout status deploy/<name>
k -n <ns> run t --image=alpine/openssl --restart=Never --rm -i -- s_client -connect <svc>:<port> -tls1_2 -brief </dev/null
```{{copy}}

**Docs**

- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/)
- [Mounted ConfigMaps are updated automatically](https://kubernetes.io/docs/concepts/configuration/configmap/#mounted-configmaps-are-updated-automatically)
- [Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/)
- [kubectl rollout restart](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_rollout/kubectl_rollout_restart/)
- [TLS Secrets](https://kubernetes.io/docs/concepts/configuration/secret/#tls-secrets)
