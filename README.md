# CKA on Killercoda

All **31 exercises** from
[theplatformlab/CKA-Certified-Kubernetes-Administrator](https://github.com/theplatformlab/CKA-Certified-Kubernetes-Administrator)
turned into graded, hands-on Killercoda scenarios, plus two timed mock exams.

Every step is machine-checked. You press **Check** and get a per-assertion pass/fail against real
cluster state, not a self-assessment.

## Publishing

1. Push this repo to GitHub (public).
2. Sign in at [killercoda.com](https://killercoda.com), open your creator profile, add the repo.
3. Every push fires a webhook; scenarios update within a minute.
4. They appear at `https://killercoda.com/<your-username>/course/exercises/<scenario-dir>`.

Before every push:

```bash
python3 tools/sync.py      # regenerate shared prelude, foreground.sh, and domain copies
python3 tools/validate.py
```

That catches the failure that wastes the most time — a `verify` script referenced in `index.json`
that is missing or not executable. Killercoda publishes broken scenarios without complaint.

## The 31 exercises

| # | Scenario | Steps | Nodes | Notes |
|---|---|---|---|---|
| 01 | `01-pod-basics` | 2 | 1 | |
| 02 | `02-multi-container-pod` | 1 | 1 | native sidecar (`restartPolicy: Always`) |
| 03 | `03-configmap-secret` | 2 | 1 | |
| 04 | `04-rbac` | 3 | 1 | includes the `deployments/scale` subresource trap |
| 05 | `05-networkpolicy` | 1 | 1 | spec-graded |
| 06 | `06-deployment-rollout` | 2 | 1 | |
| 07 | `07-statefulset` | 2 | 1 | installs local-path provisioner |
| 08 | `08-node-drain-cordon` | 2 | 2 | |
| 09 | `09-kubeadm-upgrade` | 2 | 2 | **advanced** — needs apt access |
| 10 | `10-static-pod` | 2 | 2 | |
| 11 | `11-troubleshoot-cluster` | 1 | 2 | **pre-broken** |
| 12 | `12-storage-pv-pvc` | 2 | 1 | |
| 13 | `13-helm-install-upgrade` | 2 | 1 | needs internet |
| 14 | `14-kustomize-overlays` | 1 | 1 | |
| 15 | `15-gateway-api` | 1 | 1 | CRDs installed; no controller (see intro) |
| 16 | `16-hpa` | 2 | 1 | installs metrics-server |
| 17 | `17-kubectl-debug` | 2 | 1 | ephemeral containers + node debug |
| 18 | `18-cri-dockerd-setup` | 2 | 2 | runtime prerequisites and CRI inspection |
| 19 | `19-ingress-classic` | 1 | 1 | installs ingress-nginx |
| 20 | `20-pod-security-standards` | 2 | 1 | enforce vs audit vs warn |
| 21 | `21-jobs-cronjobs` | 2 | 1 | |
| 22 | `22-priorityclass` | 2 | 1 | forces a real preemption |
| 23 | `23-resource-requests-tuning` | 2 | 2 | **pre-broken** (Pending pods) |
| 24 | `24-priorityclass-patch` | 2 | 1 | |
| 25 | `25-storage-waitforfirstconsumer` | 3 | 1 | |
| 26 | `26-cri-dockerd-setup` | 2 | 2 | **advanced**, invasive; has a restore script |
| 27 | `27-cni-tigera-install` | 2 | 2 | **advanced** — read the intro caveat |
| 28 | `28-network-policy-complex` | 3 | 1 | spec-graded |
| 29 | `29-troubleshoot-etcd-endpoint` | 1 | 1 | **pre-broken** |
| 30 | `30-tls-configuration-update` | 2 | 1 | |
| 31 | `31-argocd-gitops-setup` | 2 | 1 | needs internet |

Plus `mock-exams/mock-exam-01` (35 min, 40 pts) and `mock-exams/mock-exam-02` (40 min, 40 pts).

### How the mock exams are graded

The mocks grade the way the CKA does, not the way the exercises do:

- **Partial credit.** Each question's points are split across its requirements. The rubric is
  `mock-exams/<exam>/grader.sh`, and every `check <points> "<requirement>" <command>` line is one
  line of the score report.
- **Hidden until submit.** A step's **Check** records the answer silently and always lets you move
  on, so you can skip and return. The final **Submit** step (or `exam-submit`) re-grades everything
  against the final cluster state and writes `/opt/.exam/report.txt` with a 66% pass mark.
- **Shared-cluster safety net.** The real exam gives each question its own cluster. Here, if the
  API server is down at submit time, Q1–Q4 fall back to the score recorded at their last Check.
- `tools/sync.py` combines `grader.sh` with `tools/lib/grader-lib.sh` and embeds the result in the
  exam's `background.sh`, which installs it at `/opt/.exam/grade.sh`. Edit the rubric, then sync.

### Pre-broken scenarios

11, 23, 29 and both mock exams' Q5 arrive with something already wrong. In 29 and mock 01,
`kubectl` itself does not work until you fix it. That is deliberate: it is the only way to practise
dropping to `crictl` and `journalctl`, which is what the highest-scoring exam questions test.

### Scenarios that need outbound internet

13 (Helm charts), 15 (Gateway API CRDs), 16 (metrics-server), 19 (ingress-nginx), 26 (cri-dockerd),
27 (Tigera), 31 (Argo CD), 07 (local-path provisioner). Killercoda VMs have internet, but pulls take
time — each of those intros tells you what to wait for.

### Scenarios worth flagging

- **09 kubeadm-upgrade** does not hardcode a version. It records the cluster's starting version and
  grades on "did it go up", so it survives whatever the image ships with. You discover the target
  yourself with `apt-cache madison kubeadm`, which is the real skill.
- **26 cri-dockerd** genuinely switches node01's container runtime. If you wedge it,
  `bash /opt/restore-containerd.sh` reverts to containerd.
- **27 Tigera** runs on a cluster that already has a CNI, so Calico will not take over the network.
  The Installation resource and CIDR matching are what is graded, and the intro says so plainly.
- **15 Gateway API** has no controller, so `Programmed` stays `False`. Object correctness is graded.
- **05 and 28** grade your NetworkPolicy **specs**, not live packet drops, because a non-enforcing
  CNI would otherwise let a wrong answer pass a traffic test.

## Layout

```
exercises/           # all 31, in order — the main course
domains/             # the same scenarios regrouped by CKA exam domain
mock-exams/          # two timed, scored exams
_template/           # scaffold for new scenarios
tools/               # validate.py, new-scenario.sh
```

Killercoda only builds scenarios that live inside the course directory, so `domains/<domain>/` holds
**generated copies** of the exercises listed in its `structure.json`. Never edit a copy: edit
`exercises/<name>/` and run `tools/sync.py`, which rebuilds every copy. `validate.py` fails if a copy
has drifted or a `structure.json` path contains `..`.

## Anatomy of a scenario

```
04-rbac/
├── index.json          # title, steps, which script runs when, backend image
├── intro.md            # shown before the terminal is handed over
├── background.sh       # runs async on host01; seeds or sabotages the cluster
├── foreground.sh       # runs in the terminal; blocks until background.sh is done
├── step1.md            # task, with <details> hint and solution
├── step1-verify.sh     # runs on Check. exit 0 = pass
└── finish.md           # what to carry into the exam
```

Rules learned the hard way:

- `background.sh` runs **asynchronously**, so without a foreground script the learner gets a
  terminal before any namespace, pod or install exists. Every scenario's `intro` therefore also runs
  `foreground.sh`, which blocks until `/tmp/scenario-ready` appears. The shared prelude writes that
  marker from an `EXIT` trap, so it appears even if setup fails; failures are listed in
  `/tmp/scenario-failed` and shown in the terminal. The full trace is in `/var/log/scenario-setup.log`.
- The shared prelude at the top of every `background.sh` comes from `tools/lib/prelude.sh`.
  Edit it there and run `tools/sync.py`. It provides `wait_for_cluster`, `wait_node`, `wait_pods`,
  `wait_deploy`, `retry` and `fail`. Wait for everything you create, and wrap network calls in
  `retry`, so "ready" really means ready.
- Don't ship scripts as Killercoda `assets`. Write them from `background.sh` with a heredoc, as the
  mock exams do for `/opt/break.sh`. That keeps everything in one place and removes a delivery
  mechanism that can fail silently.
- Verify scripts run as root on `host01`. Set `KUBECONFIG=/root/.kube/config` explicitly.
- Anything a verify script needs to know about the original state must be stashed during setup
  (see `/opt/.scenario/` in 29, `/opt/.start-version` in 09). You cannot recover it afterwards.
- `jq` is not guaranteed. Every background and verify script installs it if missing.
- The executable bit matters. `git update-index --chmod=+x` if you edit through the web UI.

## Writing more scenarios

```bash
./tools/new-scenario.sh exercises 32-etcd-snapshot-restore 2
```

Scaffolds from `_template/`, writes the right number of steps into `index.json`, and registers it in
that course's `structure.json`.

The one thing missing from the source repo that is genuinely worth adding:
**`etcd-snapshot-restore`** — `etcdctl snapshot save`, destroy data, restore, repoint `--data-dir`.
It is heavily examined and not covered by any of the 31.

### Verify-script conventions

Every `*-verify.sh` inlines the same assertion library, so each scenario folder is self-contained
(Killercoda does not upload files that `index.json` never references).

```bash
assert_eq "$got" "$want" "label"
assert_ne "$got" "$bad" "label"
assert_contains "$haystack" "$needle" "label"
assert_ge "$n" 3 "label"
assert_cmd "label" kubectl get nodes
waitfor 30 kubectl get pod foo     # poll for up to 60s
need "fatal message"               # print and exit 1 immediately
done_or_die                        # last line of every verify script
```

Write checks that catch **over-granting**, not just under-granting. `04-rbac` asserts that
`can-i delete services` is `no`, because a learner who writes `verbs: ["*"]` would otherwise pass.
That is the difference between a scenario that teaches and one that rubber-stamps.

## Licence

Scenario code: MIT. Exercise content adapted from the upstream guide — check its licence before
publishing publicly.
