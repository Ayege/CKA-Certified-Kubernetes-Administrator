## Task

An nginx pod is misbehaving, and its image has no debugging tools you can rely on. Inspect it from
the inside without restarting it. Namespace `exercise-17` already exists.

1. Create pod `broken-app` in namespace `exercise-17`, running image `nginx:1.27`
2. Attach an **ephemeral** debug container with image `busybox:1.36`, **targeting** the
   `broken-app` container so that it shares its process namespace
3. From inside the debug container, run `ps aux` and confirm you can see the nginx master and
   worker processes
4. Type `exit`. The ephemeral container stays recorded in the pod spec, and that is what is graded.

<details><summary>What the checker verifies</summary>

- Pod `broken-app` exists in `exercise-17`, runs `nginx:1.27` and is `Running`
- At least one ephemeral container has been attached to it
- The ephemeral container uses a `busybox` image
- It was created with `--target=broken-app` (its `targetContainerName` is `broken-app`)

</details>

<details><summary>Hint</summary>

A pod created with `k run broken-app ...` has one container, also named `broken-app`. `--target`
takes the **container** name, not the pod name (here they happen to match). Wait for the pod to be
Ready before you attach. `k debug -h` has an example.
Docs: [Debug Running Pods → Debugging with an ephemeral debug container](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/#ephemeral-container),
[Ephemeral Containers](https://kubernetes.io/docs/concepts/workloads/pods/ephemeral-containers/).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-17 run broken-app --image=nginx:1.27
k -n exercise-17 wait --for=condition=Ready pod/broken-app --timeout=90s
k -n exercise-17 debug -it broken-app --image=busybox:1.36 --target=broken-app -- sh
```{{exec}}

Inside the debug shell:

```plain
ps aux
exit
```{{copy}}

**Why this works**

- `k debug <pod>` (without `--copy-to`) adds an entry to the pod's `spec.ephemeralContainers`. The
  pod is not restarted, and the other containers keep running.
- `--target=broken-app` puts the debug container in the **same process namespace** as that
  container, so `ps aux` lists nginx (`nginx: master process`, `nginx: worker process`).
- `-it ... -- sh` attaches your terminal to an interactive shell in busybox.
- Ephemeral containers cannot be removed. After `exit` they stay in the spec as terminated. That is
  by design, and it is how the checker sees your work.

**Common mistakes**

- Leaving out `--target`: `ps aux` shows only `sh` and `ps`, and you conclude nginx isn't running.
- Passing the pod name where the container name is needed in multi-container pods: you get
  `container "<x>" not found`.
- Forgetting `-n exercise-17`: `pods "broken-app" not found`.
- Attaching before the pod is Running: the debug container can hang in `Waiting`.

**Check it yourself**

```plain
k -n exercise-17 get pod broken-app -o jsonpath='{range .spec.ephemeralContainers[*]}{.name}{" image="}{.image}{" target="}{.targetContainerName}{"\n"}{end}'
k -n exercise-17 describe pod broken-app | grep -A4 'Ephemeral Containers'
```{{exec}}

</details>
