## Results and worked solutions

Your report is in the terminal (`cat /opt/.exam/report.txt`).

| Q | Topic | Points |
|---|---|---|
| 1 | Config injection | 7 |
| 2 | Rolling update & rollback | 8 |
| 3 | Pod Security & Jobs | 8 |
| 4 | Node maintenance | 7 |
| 5 | Troubleshooting (kubelet) | 10 |
| | **Total** (pass at 66%) | **40** |

Compare with your Mock 01 score. If both are above 30 and you finished with time left, you are
ready. If your scores are fine but you ran out of time, the problem is docs navigation speed, not
knowledge. Drill that instead of doing another mock.

<details><summary>Q1 — Config injection solution</summary>

```plain
k -n apps create cm svc-config --from-literal=TIMEOUT=30 --from-literal=RETRIES=5
k -n apps create secret generic svc-token --from-literal=API_KEY=abc123xyz
cat <<'EOF' | k apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: {name: worker, namespace: apps}
spec:
  replicas: 2
  selector: {matchLabels: {app: worker}}
  template:
    metadata: {labels: {app: worker}}
    spec:
      containers:
      - name: worker
        image: busybox:1.36
        command: [sleep, "3600"]
        envFrom:
        - configMapRef: {name: svc-config}
        env:
        - name: API_KEY
          valueFrom: {secretKeyRef: {name: svc-token, key: API_KEY}}
        volumeMounts: [{name: cfg, mountPath: /etc/svc}]
      volumes:
      - name: cfg
        configMap: {name: svc-config}
EOF
k -n apps exec deploy/worker -- sh -c 'env | grep -E "TIMEOUT|RETRIES|API_KEY"; ls /etc/svc'
```

**Why:** `envFrom` turns every ConfigMap key into an env var; `valueFrom.secretKeyRef` picks one
Secret key. A `configMap` volume writes each key as a file. Hard-coding `value: "30"` scores the env
check but loses the "comes from the ConfigMap" point, and graders look at the spec.

**Docs:** [Configure a Pod to Use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/) ·
[Distribute Credentials Securely Using Secrets](https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/)

</details>

<details><summary>Q2 — Rollout solution</summary>

```plain
k -n apps patch deploy api -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxUnavailable":1,"maxSurge":1}}}}'
k -n apps set image deploy/api nginx=nginx:1.27 && k -n apps rollout status deploy/api
k -n apps set image deploy/api nginx=nginx:1.28 && k -n apps rollout status deploy/api
k -n apps rollout history deploy/api
k -n apps rollout history deploy/api --revision=2      # confirm which revision is 1.27
k -n apps rollout undo deploy/api --to-revision=2
k -n apps rollout status deploy/api
```

**Why:** `rollout undo` with no flag goes to the *previous* revision, which happens to be right
here but is wrong in general. `--to-revision` after reading the history is the exam-safe habit.
Check the number: patching the strategy doesn't create a revision, only template changes do. The
container name for `set image` comes from `k create deployment`, which named it `nginx`.

**Docs:** [Deployments: rolling back](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment) ·
[Max Unavailable / Max Surge](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#max-unavailable)

</details>

<details><summary>Q3 — Pod Security solution</summary>

```plain
k label ns locked pod-security.kubernetes.io/enforce=restricted --overwrite
cat <<'EOF' | k apply -f -
apiVersion: batch/v1
kind: Job
metadata: {name: compliant-job, namespace: locked}
spec:
  template:
    spec:
      restartPolicy: Never
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        seccompProfile: {type: RuntimeDefault}
      containers:
      - name: job
        image: busybox:1.36
        command: [echo, done]
        securityContext:
          allowPrivilegeEscalation: false
          capabilities: {drop: [ALL]}
EOF
k -n locked get job compliant-job -w
```

**Why:** `restricted` is checked at admission. A non-compliant pod is rejected, the Job shows
`0/1` and its events say `violates PodSecurity "restricted:latest"`, listing exactly what's missing.
Read those events instead of guessing. `runAsUser: 1000` matters because busybox runs as root by
default, and `runAsNonRoot: true` alone would leave it in `CreateContainerConfigError`.

**Docs:** [Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/) ·
[Enforce Pod Security Standards with Namespace Labels](https://kubernetes.io/docs/tasks/configure-pod-container/enforce-standards-namespace-labels/) ·
[Configure a Security Context](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)

</details>

<details><summary>Q4 — Node maintenance solution</summary>

```plain
k drain node01 --ignore-daemonsets --delete-emptydir-data
k get nodes                                  # node01 SchedulingDisabled
k get deploy resilient                       # 3/3, pods moved to controlplane
k uncordon node01
k scale deploy resilient --replicas=5
k get pods -o wide -l app=resilient
```

**Why:** `drain` = cordon + evict. `--ignore-daemonsets` is required because DaemonSet pods can't
be evicted (their controller would just recreate them), and `--delete-emptydir-data` acknowledges
that emptyDir contents are lost. Existing pods don't move back after `uncordon`, which is why
scaling to 5 is how the grader sees node01 taking work again.

**Docs:** [Safely Drain a Node](https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/) ·
[kubectl drain](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_drain/)

</details>

<details><summary>Q5 — Troubleshooting solution</summary>

```plain
k get nodes                                   # node01 NotReady
ssh node01
systemctl status kubelet                      # failed / activating (auto-restart)
journalctl -u kubelet --no-pager | tail -20
#   ... unable to load client CA file /etc/kubernetes/pki/ca-bundle.crt: no such file
ls /etc/kubernetes/pki/                       # ca.crt is the real one
vim /var/lib/kubelet/config.yaml              # clientCAFile: /etc/kubernetes/pki/ca.crt
systemctl enable --now kubelet
systemctl restart kubelet
exit
k get nodes -w
```

**Why:** a NotReady node almost always means the kubelet isn't running or can't talk to the API
server. `systemctl status` and `journalctl -u kubelet` find the cause in under a minute. The
second fault is quieter: the service was also **disabled**, so a fix that only restarts it would
not survive a reboot. `systemctl enable --now` covers both.

**Docs:** [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/) ·
[Kubelet configuration file](https://kubernetes.io/docs/tasks/administer-cluster/kubelet-config-file/)

</details>
