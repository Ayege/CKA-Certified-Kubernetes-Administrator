## Task

Your security team wants three namespaces with different Pod Security postures: one hardened, one
with the baseline policy, and one that only reports violations without blocking anything.

All three namespaces already exist without labels. Add the labels:

1. Namespace `exercise-20`: `pod-security.kubernetes.io/enforce=restricted`
2. Namespace `exercise-20-baseline`: `pod-security.kubernetes.io/enforce=baseline`
3. Namespace `exercise-20-audit`: `pod-security.kubernetes.io/audit=restricted` **and**
   `pod-security.kubernetes.io/warn=restricted`, with **no** `enforce` label

<details><summary>What the checker verifies</summary>

- All three namespaces exist
- `exercise-20` has `enforce=restricted`
- `exercise-20-baseline` has `enforce=baseline`
- `exercise-20-audit` has `audit=restricted` and `warn=restricted`
- `exercise-20-audit` has **no** `enforce` label at all

</details>

<details><summary>Hint</summary>

- `k label ns <name> <key>=<value>` adds a label, and you can pass several `key=value` pairs in one
  command.
- The key format is `pod-security.kubernetes.io/<mode>`.
- Docs: [Enforce Pod Security Standards with Namespace Labels](https://kubernetes.io/docs/tasks/configure-pod-container/enforce-standards-namespace-labels/)
  and [Pod Security Admission](https://kubernetes.io/docs/concepts/security/pod-security-admission/#pod-security-admission-labels-for-namespaces).

</details>

<details><summary>Solution</summary>

```plain
k label ns exercise-20          pod-security.kubernetes.io/enforce=restricted --overwrite
k label ns exercise-20-baseline pod-security.kubernetes.io/enforce=baseline --overwrite
k label ns exercise-20-audit    pod-security.kubernetes.io/audit=restricted \
                                pod-security.kubernetes.io/warn=restricted --overwrite
```{{exec}}

**Why this works**

- The Pod Security admission controller is built into the API server and enabled by default. It
  reads these labels on every pod create or update in the namespace.
- `enforce=restricted` makes the API server reject any pod that breaks a restricted rule.
- `exercise-20-audit` gets two modes and no `enforce`, so violations are recorded and shown to you
  as warnings, but pods are still admitted.
- `--overwrite` makes the commands safe to rerun if a label already exists.

**Common mistakes**

- Misspelling the key, e.g. `pod-security.kubernetes.io/enforced` or `podsecurity...`: the label is
  just ignored, nothing is enforced, and you get no error.
- Adding `enforce=restricted` to the audit namespace "for safety": the checker requires that it
  has no enforce label, and step 2's privileged pod would then be rejected.
- Expecting labels to evict existing pods: they only apply at admission, i.e. to new pods.

**Check it yourself**

```plain
k get ns exercise-20 exercise-20-baseline exercise-20-audit --show-labels
```{{exec}}

</details>
