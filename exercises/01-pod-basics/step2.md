## Task

The team is moving to versioned releases and dropping the `tier` label. Labels can be changed on a
live pod, so do it without any disruption.

On the existing Pod `web` in namespace `exercise-01`, **without deleting or recreating it**:

1. Add label `version=v1`
2. Remove label `tier`
3. Print the pod's IP address

Label `app=web` must stay in place.

<details><summary>What the checker verifies</summary>

- Pod `web` still exists in `exercise-01`
- Label `version=v1` is present
- Label `tier` is gone
- Label `app=web` is still present
- The pod is still `Running` and has a pod IP

</details>

<details><summary>Hint</summary>

`k label` both adds and removes labels: a trailing `-` after a key removes it. For the IP, `-o wide`
adds an IP column. Docs: [Labels and Selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)
and the [kubectl Quick Reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/).

</details>

<details><summary>Solution</summary>

```plain
k label pod web -n exercise-01 version=v1
k label pod web -n exercise-01 tier-
k get pod web -n exercise-01 -o wide
```{{exec}}

**Why this works**

- Labels are metadata, so changing them never restarts the container. That is why this is safe on
  a running workload.
- `tier-` (the key followed by a minus) is the removal syntax. No value is needed.
- `-o wide` adds the `IP` and `NODE` columns. For only the IP, use
  `k get pod web -n exercise-01 -o jsonpath='{.status.podIP}'`.

**Common mistakes**

- Changing an existing label without `--overwrite`: `k label pod web app=other` fails with
  "already has a value". Not needed here, but it is the classic surprise.
- Using `k edit` to change the image or other spec fields: most Pod spec fields are immutable and
  the edit is rejected.
- Deleting and recreating the pod: it gets a new IP and new UID, which defeats the point.

**Check it yourself**

```plain
k -n exercise-01 get pod web --show-labels
```{{exec}}

</details>
