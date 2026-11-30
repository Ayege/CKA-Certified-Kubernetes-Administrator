## Task

Prove the autoscaler works. In namespace `exercise-16`:

1. Generate continuous HTTP load against Service `load-svc`
2. Wait until the HPA scales `load-app` to **more than 1 replica**
3. Confirm the HPA's TARGETS column shows a real CPU percentage, not `<unknown>`

Leave the load running until you have pressed **Check**.

<details><summary>What the checker verifies</summary>

- An HPA targeting `load-app` exists
- The HPA reports a real current CPU utilization (not unknown)
- The HPA's desired replica count is at least `2`
- The Deployment actually has at least `2` replicas
- At least `2` `load-app` pods exist in `exercise-16`

</details>

<details><summary>Hint</summary>

Run one or more throwaway busybox pods that call `wget` against `http://load-svc` in a loop, then
watch with `k -n exercise-16 get hpa -w`. Scale-up usually takes 30–90 seconds. The HPA checks every
15s and needs a few readings before it acts.
Docs: [HorizontalPodAutoscaler Walkthrough (section "Increase the load")](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/).

</details>

<details><summary>Solution</summary>

```plain
for i in 1 2 3; do
  k -n exercise-16 run loader-$i --image=busybox:1.36 --restart=Never -- \
    /bin/sh -c "while true; do wget -q -O- http://load-svc; done"
done
k -n exercise-16 get hpa -w
```{{exec}}

Press Ctrl-C once REPLICAS climbs above 1, then press **Check**. Clean up afterwards with
`k -n exercise-16 delete pod loader-1 loader-2 loader-3`.

**Why this works**

- Each loader pod sends requests nonstop. `hpa-example` burns CPU on every request, so the pods'
  average CPU climbs well past 25m (50% of the 50m request).
- The HPA computes `desired = ceil(current * currentUtilization / targetUtilization)` and patches the
  Deployment's replica count, up to `maxReplicas: 5`.
- `http://load-svc` resolves through cluster DNS because the loaders run in the same namespace.

**Common mistakes**

- Load from a single pod is sometimes too weak. Three loaders make the scale-up quick and reliable.
- Checking right after starting the load: give it a minute and watch with `-w`.
- Deleting the loaders before pressing Check: scale-down is slow (5-minute stabilisation window),
  so you would usually still pass, but don't rely on it.
- `<unknown>` that never goes away means metrics-server is not ready or the CPU request is missing.
  Go back to `k top pods -n exercise-16`.

**Check it yourself**

```plain
k -n exercise-16 get hpa
k -n exercise-16 top pods
k -n exercise-16 get deploy load-app
```{{exec}}

</details>
