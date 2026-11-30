## Results and worked solutions

Your report is in the terminal (`cat /opt/.exam/report.txt`). Pass mark: 66 / 100.

If you passed with time to spare, you're in good shape for the CKAD and for these objects on the
CKA. If you ran out of time, look at which questions took longest: they're usually the ones where
you wrote YAML that an imperative command could have produced.

<details><summary>Q1 — Secret from hard-coded variables (8)</summary>

```plain
k -n q1 create secret generic db-credentials --from-literal=DB_USER=admin --from-literal='DB_PASS=Secret123!'
k -n q1 set env deploy/api-server --from=secret/db-credentials
k -n q1 get deploy api-server -o jsonpath='{.spec.template.spec.containers[0].env}'; echo
k -n q1 rollout status deploy/api-server
```

**Why:** `kubectl set env --from=secret/...` rewrites each matching variable as
`valueFrom.secretKeyRef`, replacing the plain `value`. Quote the `!` value so the shell leaves it
alone. Editing by hand works too: swap each `value:` for a `valueFrom.secretKeyRef` with `name` and
`key`.

**Docs:** [Secrets as environment variables](https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/#define-container-environment-variables-using-secret-data) ·
[kubectl set env](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_set/kubectl_set_env/)

</details>

<details><summary>Q2 — CronJob (6)</summary>

```plain
k -n q2 create cronjob backup-job --image=busybox:latest --schedule='*/30 * * * *' $do -- echo "Backup completed" > q2.yaml
# edit q2.yaml:
#   spec.successfulJobsHistoryLimit: 3
#   spec.failedJobsHistoryLimit: 2
#   spec.jobTemplate.spec.activeDeadlineSeconds: 300
#   spec.jobTemplate.spec.template.spec.restartPolicy: Never   (generated as OnFailure)
k apply -f q2.yaml
```

**Why:** the history limits belong to the **CronJob** spec. `activeDeadlineSeconds` belongs to the
**Job** spec (`jobTemplate.spec`), and `restartPolicy` to the **pod** template. Putting a field
one level off is the classic mistake: the API either rejects it or silently ignores it.

**Docs:** [CronJob](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/) ·
[Job termination and cleanup](https://kubernetes.io/docs/concepts/workloads/controllers/job/#job-termination-and-cleanup)

</details>

<details><summary>Q3 — ServiceAccount, Role, RoleBinding (9)</summary>

```plain
k -n q3 logs log-collector | tail -1
k -n q3 create sa log-sa
k -n q3 create role log-role --verb=get,list,watch --resource=pods
k -n q3 create rolebinding log-rb --role=log-role --serviceaccount=q3:log-sa
k -n q3 get pod log-collector -o yaml > q3.yaml      # set spec.serviceAccountName: log-sa
k replace --force -f q3.yaml
k auth can-i list pods -n q3 --as=system:serviceaccount:q3:log-sa
```

**Why:** a pod's ServiceAccount can't be changed in place (`serviceAccountName` is immutable on a
running pod), so you recreate it. `replace --force` deletes and recreates in one step. The log line
tells you exactly which verb and resource are missing; grant those and nothing more.

**Docs:** [Configure Service Accounts for Pods](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/) ·
[Using RBAC Authorization](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)

</details>

<details><summary>Q4 — Pick the right ServiceAccount (5)</summary>

```plain
k -n q4 get rolebindings -o wide        # monitor-binding: metrics-reader -> monitor-sa
k -n q4 describe role metrics-reader    # get,list on pods,services
k -n q4 get pod metrics-pod -o yaml > q4.yaml   # serviceAccountName: monitor-sa
k replace --force -f q4.yaml
```

**Why:** `-o wide` on RoleBindings shows the role and the subjects in one line. `admin-sa` would
also "work", but it's bound to `full-access` (`*` on everything), and least privilege is part of the
answer. `view-only` isn't bound to anyone, so `wrong-sa` has no permissions at all.

**Docs:** [RBAC: RoleBinding examples](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#rolebinding-and-clusterrolebinding)

</details>

<details><summary>Q5 — Podman build and save (7)</summary>

```plain
cd /root/app-source
podman build -t my-app:1.0 .
podman images | grep my-app
podman save -o /root/my-app.tar my-app:1.0
tar -tf /root/my-app.tar | head
```

**Why:** `podman build -t name:tag <context>` reads the `Dockerfile` in the context directory.
`podman save -o` writes a docker-archive tarball (`manifest.json` plus layers) that
`podman load` or `docker load` can import elsewhere. Podman stores the image as
`localhost/my-app:1.0`, which is expected.

**Docs:** [Images](https://kubernetes.io/docs/concepts/containers/images/) (the exam environment
documents Podman/Docker via `--help`, so practise `podman build --help` and `podman save --help`)

</details>

<details><summary>Q6 — Canary deployment (8)</summary>

```plain
k -n q6 scale deploy web-app --replicas=8
k -n q6 create deploy web-app-canary --image=nginx:1.27-alpine --replicas=2 $do > q6.yaml
# in q6.yaml set BOTH spec.selector.matchLabels and spec.template.metadata.labels to:
#   app: webapp
#   version: v2
k apply -f q6.yaml
k -n q6 get endpoints web-service -o jsonpath='{range .subsets[*].addresses[*]}{.ip} {end}' | wc -w   # 10
```

**Why:** the Service selects only `app=webapp`, so it load-balances over every pod with that
label: 8 v1 and 2 v2 give roughly an 80/20 split. Each Deployment's selector must include `version`.
Otherwise the canary's selector also matches the v1 pods and the two controllers fight over them.

**Docs:** [Canary deployments](https://kubernetes.io/docs/concepts/workloads/management/#canary-deployments) ·
[Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)

</details>

<details><summary>Q7 — NetworkPolicy via pod labels (6)</summary>

```plain
k -n q7 get netpol -o yaml | grep -A3 -E 'podSelector|from'
k -n q7 label pod frontend role=frontend --overwrite
k -n q7 label pod backend  role=backend  --overwrite
k -n q7 label pod database role=db       --overwrite
k -n q7 get pods --show-labels
```

**Why:** policies select pods by label, so changing labels changes which policies apply, live and
without restarting anything. `--overwrite` is required because each pod already has a `role` label.
Note the database label is `db`, not `database`. Read the policy rather than guessing.

**Docs:** [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/) ·
[Labels and Selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)

</details>

<details><summary>Q8 — Fix a broken Deployment manifest (6)</summary>

```plain
k apply -f /root/broken-deploy.yaml      # no matches for kind "Deployment" in version "extensions/v1beta1"
vim /root/broken-deploy.yaml
#   apiVersion: apps/v1
#   spec:
#     replicas: 2
#     selector:
#       matchLabels:
#         app: broken-app
k apply -f /root/broken-deploy.yaml
k -n q8 rollout status deploy/broken-deploy
```

**Why:** `extensions/v1beta1` Deployments were removed in Kubernetes 1.16. In `apps/v1`, `selector`
is required and must match the template labels, or the API rejects the object.
`kubectl explain deployment` shows the current group/version.

**Docs:** [Deprecated API Migration Guide](https://kubernetes.io/docs/reference/using-api/deprecation-guide/) ·
[Deployment spec: selector](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#selector)

</details>

<details><summary>Q9 — Rolling update and rollback (5)</summary>

```plain
k -n q9 set image deploy/app-v1 nginx=nginx:1.25
k -n q9 rollout status deploy/app-v1
k -n q9 rollout undo deploy/app-v1
k -n q9 rollout status deploy/app-v1
k -n q9 rollout history deploy/app-v1
```

**Why:** `set image <container>=<image>` changes the pod template, which creates a new ReplicaSet
(a new revision). `rollout undo` with no flag returns to the previous revision. The history then
shows revisions 2 and 3, because rolling back re-numbers the old template as the newest revision.

**Docs:** [Rolling back a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment)

</details>

<details><summary>Q10 — Readiness probe (7)</summary>

```plain
k -n q10 patch deploy api-deploy --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/readinessProbe","value":{"httpGet":{"path":"/ready","port":8080},"initialDelaySeconds":5,"periodSeconds":10}}]'
k -n q10 rollout status deploy/api-deploy
```

**Why:** a readiness probe controls whether a pod receives Service traffic; a liveness probe
controls restarts. During a rollout, new pods count as available only once the readiness probe
passes, so a wrong path or port leaves the rollout stuck. `k edit` works just as well; the patch
is simply faster to repeat.

**Docs:** [Configure Liveness, Readiness and Startup Probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)

</details>

<details><summary>Q11 — Security context (5)</summary>

```plain
k -n q11 edit deploy secure-app
#   spec.template.spec.securityContext:
#     runAsUser: 1000
#   spec.template.spec.containers[name=app].securityContext:
#     capabilities:
#       add: ["NET_ADMIN"]
k -n q11 rollout status deploy/secure-app
k -n q11 exec deploy/secure-app -- id     # uid=1000
```

**Why:** `runAsUser` can be set at pod level (all containers) or container level. Capabilities exist
**only** at container level; there's no pod-level `capabilities` field, and the API rejects one.

**Docs:** [Configure a Security Context](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)

</details>

<details><summary>Q12 — Fix a Service selector (4)</summary>

```plain
k -n q12 get pods --show-labels
k -n q12 patch svc web-svc -p '{"spec":{"selector":{"app":"webapp","tier":"frontend"}}}'
k -n q12 get endpoints web-svc
```

**Why:** a strategic-merge patch *merges* maps, so patching only `app` would keep any other keys.
Here the old selector has only `app`, so the result is exactly `app=webapp, tier=frontend`. Empty
endpoints almost always mean the selector doesn't match, or the pods aren't Ready.

**Docs:** [Service](https://kubernetes.io/docs/concepts/services-networking/service/) ·
[Debug Services](https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/)

</details>

<details><summary>Q13 — NodePort Service (5)</summary>

```plain
k -n q13 expose deploy api-server --name=api-nodeport --type=NodePort --port=80 --target-port=9090
k -n q13 get svc api-nodeport
```

**Why:** `expose` copies the Deployment's selector (`app=api`). `--port` is what clients inside the
cluster use, `--target-port` is the container port, and Kubernetes assigns the node port
(30000–32767) unless you set it.

**Docs:** [Service type NodePort](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport) ·
[kubectl expose](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_expose/)

</details>

<details><summary>Q14 — Ingress (7)</summary>

```plain
k -n q14 create ingress web-ingress --rule='web.example.com/*=web-svc:8080'
k -n q14 get ingress web-ingress -o yaml | grep -A8 rules
```

**Why:** in `kubectl create ingress`, a trailing `/*` means `path: /` with `pathType: Prefix`; without
the `*` you get `Exact`. The generated object is always `networking.k8s.io/v1`. Learning that one
flag saves writing 20 lines of YAML.

**Docs:** [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/) ·
[kubectl create ingress](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_create/kubectl_create_ingress/)

</details>

<details><summary>Q15 — Fix an Ingress pathType (5)</summary>

```plain
k apply -f /root/fix-ingress.yaml        # Unsupported value: "InvalidType"
sed -i 's/pathType: InvalidType/pathType: Prefix/' /root/fix-ingress.yaml
k apply -f /root/fix-ingress.yaml
k -n q15 get ingress api-ingress
```

**Why:** the only valid values are `Prefix`, `Exact` and `ImplementationSpecific`, and the error
message lists them. `Prefix` matches `/api` and everything under it (`/api/v1`), while `Exact`
matches only `/api`.

**Docs:** [Ingress: path types](https://kubernetes.io/docs/concepts/services-networking/ingress/#path-types)

</details>

<details><summary>Q16 — Requests and limits under a quota (7)</summary>

```plain
k -n q16 describe resourcequota          # limits.cpu 4, limits.memory 8Gi
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: resource-pod, namespace: q16}
spec:
  containers:
  - name: web
    image: nginx:latest
    resources:
      requests: {cpu: 100m, memory: 128Mi}
      limits:   {cpu: "2", memory: 4Gi}
EOF
k -n q16 describe resourcequota          # Used column now counts the pod
```

**Why:** once a quota covers `limits.cpu` / `limits.memory`, every new pod in the namespace **must**
declare those limits or it's rejected at admission. The same goes for requests. Half of `4` CPU is
`2` (or `2000m`), and half of `8Gi` is `4Gi`.

**Docs:** [Resource Quotas](https://kubernetes.io/docs/concepts/policy/resource-quotas/) ·
[Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)

</details>

<small>Questions adapted from
[aravind4799/CKAD-Practice-Questions](https://github.com/aravind4799/CKAD-Practice-Questions);
solutions and grading written for this lab.</small>
