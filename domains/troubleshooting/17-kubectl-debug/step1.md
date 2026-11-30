## Task

1. Namespace `exercise-17`, pod `broken-app` running `nginx:1.27`
2. Attach an **ephemeral** debug container using `busybox:1.36`, targeting the `broken-app`
   container so you share its process namespace
3. From inside, run `ps aux` and confirm you can see the nginx process
4. Exit

<details><summary>Hint</summary>

The container in a pod created by `k run broken-app --image=nginx:1.27` is named `broken-app`.
`--target` takes the container name, not the pod name — here they happen to match.

</details>

<details><summary>Solution</summary>

```plain
k create ns exercise-17
k -n exercise-17 run broken-app --image=nginx:1.27
k -n exercise-17 wait --for=condition=Ready pod/broken-app --timeout=90s
k -n exercise-17 debug -it broken-app --image=busybox:1.36 --target=broken-app -- sh
```{{exec}}

Inside: `ps aux`, then `exit`.

</details>
