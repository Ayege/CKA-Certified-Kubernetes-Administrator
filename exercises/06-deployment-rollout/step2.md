## Task

1. Set the image to `nginx:9.9.9-does-not-exist` and watch the pods
2. Find the revision number that ran `nginx:1.27`
3. Roll back **to that specific revision** — not a bare `undo`
4. Confirm 3 replicas are available again

<details><summary>Hint</summary>

`k rollout history deploy/web --revision=<n>` shows one revision's image.
`k rollout undo deploy/web --to-revision=<n>` targets it.

With `maxUnavailable=0` the old pods stay up, so nothing goes down — the new pods just sit in
`ImagePullBackOff`. That is precisely why the setting matters.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-06 set image deploy/web nginx=nginx:9.9.9-does-not-exist
k -n exercise-06 get pods
k -n exercise-06 rollout history deploy/web
k -n exercise-06 rollout undo deploy/web --to-revision=2
k -n exercise-06 rollout status deploy/web
```{{exec}}

</details>
