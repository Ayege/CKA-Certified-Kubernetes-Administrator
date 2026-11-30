## Task

In `exercise-06`:

1. Set `maxUnavailable: 0` and `maxSurge: 1`
2. Update the image to `nginx:1.27`
3. Wait for the rollout to complete

<details><summary>Solution</summary>

```plain
k -n exercise-06 patch deploy web -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
k -n exercise-06 set image deploy/web nginx=nginx:1.27
k -n exercise-06 rollout status deploy/web
```{{exec}}

</details>
