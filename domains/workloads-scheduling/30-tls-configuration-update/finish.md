## Done

The generalisable lesson, which shows up far beyond TLS:

| how config is injected | does a ConfigMap edit reach the process? |
|---|---|
| `env` / `envFrom` | **no** — env vars are frozen at pod start |
| `volumeMounts` | the *file* updates, but the process must reload |
| `subPath` mount | **no** — subPath mounts never update, ever |

So "I changed the ConfigMap and nothing happened" has three different explanations, and
`kubectl rollout restart deploy/<name>` fixes all of them. Learn that command — it is the fastest
safe restart in kubectl and it preserves rollout history.
