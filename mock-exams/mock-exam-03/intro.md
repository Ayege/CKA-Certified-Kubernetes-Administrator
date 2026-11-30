## Mock Exam 03 — CKAD-style

Sixteen tasks. **120 minutes. 100 points. Pass mark 66%.**

This exam is application-focused, the way the CKAD is: Secrets, CronJobs, ServiceAccounts and RBAC,
building images, canary releases, NetworkPolicy, probes, security contexts, Services, Ingress and
resource quotas. It's also good CKA practice, since most of these objects appear on both exams.

### How it's graded (like the real exam)

- **Partial credit.** Each question's points are split across its requirements.
- **Hidden until you submit.** **Check** records your answer silently, and you can skip and come
  back. The last step, **Submit**, grades everything against the final cluster state.
- **Exact names and namespaces, or no points.** Every question has its own namespace, `q1` to `q16`.

### Tactics

- Points vary from 4 to 9. Read them all first and bank the quick ones (Q12, Q9, Q13, Q4).
- Use imperative commands wherever they exist (`create secret`, `create cronjob`, `create role`,
  `expose`, `set image`, `rollout undo`). Write YAML only for the fields they can't set.
- Two questions edit files in `/root`. The file is graded as well as the cluster.

Run `remaining` for your clock. The terminal waits until the exam environment is ready (Podman is
installed during setup, so allow a few minutes), and your clock starts then.

<small>Questions adapted from
[aravind4799/CKAD-Practice-Questions](https://github.com/aravind4799/CKAD-Practice-Questions).</small>
