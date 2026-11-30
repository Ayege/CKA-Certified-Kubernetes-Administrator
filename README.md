# CKA Practice Labs on Killercoda

Hands-on, auto-graded practice for the **Certified Kubernetes Administrator (CKA)** exam:
31 exercises covering every curriculum domain, plus four timed mock exams (three CKA, including a
full-length one, and one CKAD-style) scored the way the real exams are.

**Start here:** [Exercises](https://killercoda.com/ayege/course/exercises) ·
[Mock exams](https://killercoda.com/ayege/course/mock-exams) ·
[4-week study plan](STUDY-PLAN.md)

Each lab runs on a real kubeadm cluster in your browser. Nothing to install.

---

## How a lab works

1. **Setup runs first.** The terminal shows "Setting up your scenario…" until the namespaces,
   workloads and any broken components are in place, usually 1–4 minutes.
2. **Read the task.** Every step has the same layout:
   - **Task**: exact names, images, namespaces and values
   - **What the checker verifies**: collapsed, so you can see what's graded without spoilers
   - **Hint**: where to start, plus a link to the kubernetes.io page you'd use in the exam
   - **Solution**: the commands, then *why this works*, *common mistakes* and *check it yourself*
3. **Press Check.** The step is graded against live cluster state, one PASS/FAIL line per
   requirement. Checks also catch over-granting, so `verbs: ["*"]` doesn't pass an RBAC task.
4. **Finish page.** Key takeaways, the fastest exam-time commands, and the docs to bookmark.

Aliases are preinstalled: `k`, `kn <namespace>`, `$do` (`--dry-run=client -o yaml`) and `$now`
(`--force --grace-period=0`).

## Exercises

| # | Exercise | CKA domain | Steps | Nodes | Notes |
|---|---|---|---|---|---|
| 01 | [Pod Basics](exercises/01-pod-basics) | Workloads | 2 | 1 |  |
| 02 | [Multi-Container Pod (Native Sidecar)](exercises/02-multi-container-pod) | Workloads | 1 | 1 | native sidecar (`restartPolicy: Always`) |
| 03 | [ConfigMap & Secret](exercises/03-configmap-secret) | Workloads | 2 | 1 |  |
| 04 | [RBAC](exercises/04-rbac) | Cluster Arch | 3 | 1 | includes the `deployments/scale` subresource trap |
| 05 | [NetworkPolicy Basics](exercises/05-networkpolicy) | Networking | 1 | 1 | spec-graded |
| 06 | [Deployment Rollout & Rollback](exercises/06-deployment-rollout) | Workloads | 2 | 1 |  |
| 07 | [StatefulSet](exercises/07-statefulset) | Workloads | 2 | 1 | installs local-path provisioner |
| 08 | [Node Drain & Cordon](exercises/08-node-drain-cordon) | Troubleshooting | 2 | 2 |  |
| 09 | [kubeadm Upgrade](exercises/09-kubeadm-upgrade) | Cluster Arch | 2 | 2 | **advanced** — needs apt access |
| 10 | [Static Pod](exercises/10-static-pod) | Cluster Arch | 2 | 2 |  |
| 11 | [Troubleshoot Cluster (Node NotReady)](exercises/11-troubleshoot-cluster) | Troubleshooting | 1 | 2 | **pre-broken** |
| 12 | [Storage: PV & PVC](exercises/12-storage-pv-pvc) | Storage | 2 | 1 |  |
| 13 | [Helm Install & Upgrade](exercises/13-helm-install-upgrade) | Workloads | 2 | 1 | needs internet |
| 14 | [Kustomize Overlays](exercises/14-kustomize-overlays) | Workloads | 1 | 1 |  |
| 15 | [Gateway API](exercises/15-gateway-api) | Networking | 1 | 1 | CRDs installed; no controller (see intro) |
| 16 | [Horizontal Pod Autoscaler](exercises/16-hpa) | Workloads | 2 | 1 | installs metrics-server |
| 17 | [kubectl debug](exercises/17-kubectl-debug) | Troubleshooting | 2 | 1 | ephemeral containers + node debug |
| 18 | [Container Runtime Prerequisites](exercises/18-cri-dockerd-setup) | Cluster Arch | 2 | 2 | runtime prerequisites and CRI inspection |
| 19 | [Classic Ingress](exercises/19-ingress-classic) | Networking | 1 | 1 | installs ingress-nginx |
| 20 | [Pod Security Standards](exercises/20-pod-security-standards) | Troubleshooting | 2 | 1 | enforce vs audit vs warn |
| 21 | [Jobs & CronJobs](exercises/21-jobs-cronjobs) | Workloads | 2 | 1 |  |
| 22 | [PriorityClass & Preemption](exercises/22-priorityclass) | Workloads | 2 | 1 | forces a real preemption |
| 23 | [Resource Requests Tuning](exercises/23-resource-requests-tuning) | Workloads | 2 | 2 | **pre-broken** (Pending pods) |
| 24 | [PriorityClass via kubectl patch](exercises/24-priorityclass-patch) | Workloads | 2 | 1 |  |
| 25 | [StorageClass: WaitForFirstConsumer](exercises/25-storage-waitforfirstconsumer) | Storage | 3 | 1 |  |
| 26 | [cri-dockerd Runtime Switch](exercises/26-cri-dockerd-setup) | Cluster Arch | 2 | 2 | **advanced**, invasive; has a restore script |
| 27 | [CNI: Tigera Operator & Calico](exercises/27-cni-tigera-install) | Cluster Arch | 2 | 2 | **advanced** — read the intro caveat |
| 28 | [Complex NetworkPolicy](exercises/28-network-policy-complex) | Networking | 3 | 1 | spec-graded |
| 29 | [Broken Cluster: API Server Cannot Reach etcd](exercises/29-troubleshoot-etcd-endpoint) | Troubleshooting | 1 | 1 | **pre-broken** |
| 30 | [TLS Configuration Update](exercises/30-tls-configuration-update) | Workloads | 2 | 1 |  |
| 31 | [Argo CD GitOps Setup](exercises/31-argocd-gitops-setup) | Cluster Arch | 2 | 1 | needs internet |

Curriculum weights: Troubleshooting 30% · Cluster Architecture 25% · Networking 20% ·
Workloads & Scheduling 15% · Storage 10%.

**Pre-broken labs** (11, 23, 29, Q5 of Mocks 01 and 02, and Q17 of Mock 04) start with something
already wrong. In 29, Mock 01 and Mock 04, `kubectl` itself doesn't work until you fix it. That's deliberate: it's the only way to
practise dropping to `crictl`, `journalctl` and static-pod manifests.

**Labs that download things** (07, 13, 15, 16, 19, 26, 27, 31) take longer to set up. If a download
fails, the terminal says so when setup finishes.

**Worth knowing before you start:**

- **09 kubeadm upgrade** doesn't hardcode a version. It records the starting version and grades
  "went up by one patch, on both nodes". You find the target with `apt-cache madison kubeadm`.
- **26 cri-dockerd** really switches node01's runtime. If you wedge it, run
  `bash /opt/restore-containerd.sh`.
- **27 Tigera** runs on a cluster that already has a CNI, so Calico won't take over. The
  Installation resource and CIDR matching are what's graded.
- **15 Gateway API** has no controller, so `Programmed` stays `False`. Object correctness is graded.
- **05 and 28** grade your NetworkPolicy specs rather than live traffic, because a CNI that doesn't
  enforce policy would let a wrong answer pass.

## Mock exams

| Exam | Time | Points | Covers |
|---|---|---|---|
| [Mock Exam 01](mock-exams/mock-exam-01) | 35 min | 40 | RBAC, scheduling, NetworkPolicy, storage, control-plane repair |
| [Mock Exam 02](mock-exams/mock-exam-02) | 40 min | 40 | Config injection, rollouts, Pod Security, node maintenance, kubelet repair |
| [Mock Exam 03 — CKAD-style](mock-exams/mock-exam-03) | 120 min | 100 | 16 app-focused tasks: Secrets, CronJobs, RBAC, Podman builds, canary, probes, security context, Services, Ingress, quotas |
| [Mock Exam 04 — full length](mock-exams/mock-exam-04) | 120 min | 100 | 17 tasks across the 2025 curriculum: Helm, Gateway API, CRDs, sidecars, HPA, PriorityClass, cri-dockerd, StorageClass, TLS, `kubectl patch`, etcd-endpoint repair |

The mocks are graded like the CKA, not like the exercises:

- **Partial credit.** Each question's points are split across its requirements.
- **Hidden until you submit.** **Check** records your answer silently and always lets you move on,
  so you can skip and come back. The final **Submit** step (or `exam-submit`) grades everything
  against the final cluster state. Your report goes to `/opt/.exam/report.txt`, with a 66% pass mark.
- **Shared-cluster safety net.** The real exam gives each question its own cluster. Here, if the API
  server is still down at submit, the other questions keep the score from their last Check. Mock 03
  gives every question its own namespace (`q1`–`q16`). Mock 04 reseeds its 17 questions so they
  don't collide, but a few deliberately interact (Q1's PVC and Q13's default StorageClass).
- **Worked solutions** with explanations and docs links are on each exam's final page.
- Run `remaining` in the terminal for the clock.

---

## For maintainers

### Repository layout

```
exercises/            31 lab scenarios (Killercoda course "exercises")
  NN-name/
    index.json        title, steps, backend image (1 or 2 nodes)
    intro.md          concept, what you'll do
    background.sh     async setup: shared prelude + seeding/sabotage (generated prelude)
    foreground.sh     blocks the terminal until setup finishes (generated)
    stepN.md          task / checker / hint / solution
    stepN-verify.sh   runs on Check; exit 0 = pass
    finish.md         takeaways + docs
mock-exams/           4 timed exams (Killercoda course "mock-exams")
  mock-exam-NN/
    grader.sh         the scoring rubric (embedded into background.sh by sync)
    stepN-verify.sh   records the answer silently; the last step = submit
tools/
  sync.py             regenerates prelude, foreground.sh and embedded graders
  validate.py         pre-push checks
  new-scenario.sh     scaffolds a scenario from _template/
  lib/
    prelude.sh        shared setup helpers for every background.sh
    foreground.sh     the "wait for setup" script
    grader-lib.sh     CKA-style scoring engine for the mock exams
_template/            scaffold for new scenarios
structure.json        course order on Killercoda
STUDY-PLAN.md         4-week plan that sequences the labs
```

### Publishing

Killercoda rebuilds from this repo on every push to `main` (via the webhook added when the repo
was linked in the Killercoda creator profile). Before pushing:

```bash
python3 tools/sync.py       # regenerate shared/generated files
python3 tools/validate.py   # fail fast on broken references
git push origin main
```

Then check the latest sync under **Creator → Repository** on killercoda.com, and start a **new**
session to test. Open sessions keep the old version.

`validate.py` catches what Killercoda publishes without complaint: a referenced file that is missing
or not executable, a script without a shebang, a scenario whose setup the terminal doesn't wait
for, and `structure.json` paths that leave the course directory.

### Adding a scenario

```bash
./tools/new-scenario.sh exercises 32-etcd-snapshot-restore 2
```

This copies `_template/`, writes the steps into `index.json`, and registers the scenario in
`exercises/structure.json`. Then write `background.sh` after the prelude marker, the step files in
the format above, and the verify scripts.

The most valuable missing lab is **etcd snapshot & restore** (`etcdctl snapshot save`, destroy
data, restore, repoint `--data-dir`). It's heavily examined and none of the 31 cover it.

### Setup scripts (`background.sh`)

- It runs **asynchronously**. `foreground.sh` holds the terminal until `/tmp/scenario-ready`
  exists. The prelude writes that marker from an `EXIT` trap, so it appears even when setup fails.
  Failures are listed in `/tmp/scenario-failed` (shown to the learner), and the full trace is in
  `/var/log/scenario-setup.log`.
- Everything above `# ---- end prelude ----` is generated from `tools/lib/prelude.sh`. Edit it
  there, then run `sync.py`.
- Prelude helpers: `wait_for_cluster`, `wait_node node01` (2-node images), `wait_pods <ns>`,
  `wait_deploy <ns> <name>`, `retry <n> <cmd>`, `fail "<msg>"`.
- **Create every namespace a task names**, and wait for everything you create, so the learner never
  starts before the scenario exists.
- Don't use Killercoda `assets`. Write helper scripts from `background.sh` with a heredoc, as the
  mock exams do for `/opt/break.sh`.
- Anything a verify script needs about the original state must be saved during setup (see
  `/opt/.scenario/` in 29 and `/opt/.start-version` in 09).

### Verify scripts (exercises)

They run as root on the control plane, and each one inlines the same small assertion library, so
every scenario folder is self-contained:

```bash
assert_eq "$got" "$want" "label"      assert_ne "$got" "$bad" "label"
assert_contains "$hay" "$needle" "l"  assert_ge "$n" 3 "label"
assert_cmd "label" kubectl get nodes  waitfor 30 kubectl get pod foo   # polls up to 60s
need "fatal message"                  done_or_die                       # always the last line
```

Write checks that catch **over-granting**, not just under-granting: `04-rbac` asserts that
`can-i delete services` is `no`. And keep each step's "What the checker verifies" list in sync with
its script.

### Mock-exam rubrics

`mock-exams/<exam>/grader.sh` defines one function per question, built from lines like:

```bash
check 2 "RoleBinding (not ClusterRoleBinding) ops/ci-log-access" <command that exits 0 on success>
```

Each question's points must add up to its weight. `sync.py` embeds the rubric plus
`tools/lib/grader-lib.sh` into the exam's `background.sh`, which installs it as
`/opt/.exam/grade.sh`.

### Gotchas

- The executable bit matters. If you edit through the GitHub web UI, run
  `git update-index --chmod=+x <file>`.
- Inside a ```` ```{{exec}} ```` block, never put a blocking command (`-w`, `watch`) before other
  lines, because the later lines never run.
- In `stepN.md`, leave a blank line after every `<summary>` line, or Killercoda won't render the
  Markdown inside.

## Credits & licence

Exercise topics adapted from
[theplatformlab/CKA-Certified-Kubernetes-Administrator](https://github.com/theplatformlab/CKA-Certified-Kubernetes-Administrator).
Mock Exam 03's questions are adapted from
[aravind4799/CKAD-Practice-Questions](https://github.com/aravind4799/CKAD-Practice-Questions), which
publishes no licence. Mock Exam 04's questions are adapted from
[markdjones82/CKA-PREP-2025-v2](https://github.com/markdjones82/CKA-PREP-2025-v2/tree/custom-main),
which also publishes no licence. Check all sources' terms before redistributing that content.
Scenario code: MIT.
