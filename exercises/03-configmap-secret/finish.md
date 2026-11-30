## Done

**Takeaways**

- `k create cm` / `k create secret generic` with `--from-literal` (or `--from-file`) is the fastest
  way to create both. The secret command handles base64 for you.
- `envFrom` imports every key at once. Use `env.valueFrom.configMapKeyRef` or `secretKeyRef` only
  when a question names an env var that differs from the key.
- Mounted ConfigMaps update in place without a restart; environment variables do not. That
  difference is a common exam question in its own right.
- Base64 is not encryption. Use `echo -n` when encoding by hand, or `stringData:` for plain text.

**Fastest exam commands**

```plain
k -n <ns> create cm app-config --from-literal=K=V --from-literal=K2=V2
k -n <ns> create secret generic db-creds --from-literal=USER=admin
k -n <ns> get secret db-creds -o jsonpath='{.data.USER}' | base64 -d
```{{copy}}

**Docs**

- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/)
- [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
- [Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/)
- [Distribute Credentials Securely Using Secrets](https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/)
- [Managing Secrets using kubectl](https://kubernetes.io/docs/tasks/configmap-secret/managing-secret-using-kubectl/)
