### Q3 — 8 points · Cluster Architecture

1. Namespace `locked` labelled to **enforce** the `restricted` Pod Security Standard
2. In `locked`, a Job `compliant-job` running `busybox:1.36` with command `echo done`, which
   **satisfies `restricted`** and completes successfully

The Job must actually reach `1/1` completions. If the pod is rejected at admission, you have not
met the standard.

<details><summary>What restricted requires</summary>

Not a hint, a spec: `runAsNonRoot: true`, `allowPrivilegeEscalation: false`,
`capabilities.drop: ["ALL"]`, and `seccompProfile.type: RuntimeDefault`.
`runAsNonRoot` is enforced at container start, so the container must also run as a non-zero UID.

</details>

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
