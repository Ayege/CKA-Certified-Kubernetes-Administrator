## Task

You are upgrading a live web service and are not allowed to drop below full capacity while doing it.

Deployment `web` in namespace `exercise-06` already exists (3 replicas, `nginx:1.25`). On it:

1. Set the rolling-update strategy to `maxUnavailable: 0` and `maxSurge: 1`
2. Update the image of container `nginx` to `nginx:1.27`
3. Wait for the rollout to complete, with all 3 replicas available

<details><summary>What the checker verifies</summary>

- Deployment `web` exists in `exercise-06`
- Its container image is `nginx:1.27`
- `spec.strategy.rollingUpdate.maxUnavailable` is `0` and `maxSurge` is `1`
- 3 replicas are available and 3 are updated
- `rollout history` shows at least 2 revisions

</details>

<details><summary>Hint</summary>

The strategy lives at `spec.strategy.rollingUpdate` (`k explain deploy.spec.strategy`); change it with
`k edit` or `k patch`. The image changes with `k set image deploy/<name> <container>=<image>`.
Docs: [Deployments: Updating a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#updating-a-deployment)
and [Rolling Update Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-update-deployment).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-06 patch deploy web -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
k -n exercise-06 set image deploy/web nginx=nginx:1.27
k -n exercise-06 rollout status deploy/web --timeout=120s
```{{exec}}

**Why this works**

- The patch only touches the strategy. Strategy is not part of the pod template, so it does not
  create a revision or restart any pod.
- `maxUnavailable: 0` + `maxSurge: 1` means: start one new pod, wait until it is ready, remove one
  old pod, repeat. Capacity never drops below 3.
- `set image deploy/web nginx=nginx:1.27` changes the pod template, which creates revision 2. The
  `nginx` before `=` is the **container name**, which `kubectl create deployment` set from the image
  name.
- `rollout status` returns once all replicas run the new template.

**Common mistakes**

- `k set image deploy/web web=nginx:1.27`: there is no container called `web`, so the command fails
  with "unable to find container named web".
- Patching with strings (`"0"`) instead of numbers: `maxUnavailable` accepts an integer or a
  percentage string like `"25%"`, and `"0"` is rejected as an invalid percentage.
- Using `k edit` and also changing something else in the template: you get extra revisions, which
  makes step 2's revision numbers different from the solution.

**Check it yourself**

```plain
k -n exercise-06 get deploy web -o jsonpath='{.spec.strategy.rollingUpdate}{"\n"}'
k -n exercise-06 rollout history deploy/web
```{{exec}}

</details>
