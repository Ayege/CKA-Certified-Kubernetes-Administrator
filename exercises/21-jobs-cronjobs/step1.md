## Task

A cleanup task has to run exactly three times, and the runs must not overlap. Model it as a Job.

Create it in the **`default`** namespace:

1. Job `cleanup-job`
2. Image `busybox:1.37`, command `echo "Cleanup complete"`
3. `completions: 3` and `parallelism: 1`, so three successful runs, one at a time
4. Wait until it shows `3/3` completions, then read the logs of one of its pods

<details><summary>What the checker verifies</summary>

- Job `cleanup-job` exists in `default`
- `completions` is `3` and `parallelism` is `1`
- The container image is a `busybox` image
- The Job reports 3 succeeded pods (it waits up to about 80s)
- At least 3 pods carrying the label `job-name=cleanup-job` were created
- The Job's logs contain `Cleanup complete`

</details>

<details><summary>Hint</summary>

- `k create job cleanup-job --image=busybox:1.37 $do -- echo "Cleanup complete" > job.yaml`
  generates the skeleton. `kubectl create job` has no `--completions` flag, so add the two fields
  under `spec:` by hand.
- `k explain job.spec.completions` shows where the field lives.
- Docs: [Jobs](https://kubernetes.io/docs/concepts/workloads/controllers/job/), see
  [Parallel execution for Jobs](https://kubernetes.io/docs/concepts/workloads/controllers/job/#parallel-jobs).

</details>

<details><summary>Solution</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: batch/v1
kind: Job
metadata: {name: cleanup-job}
spec:
  completions: 3
  parallelism: 1
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: c
        image: busybox:1.37
        command: ["echo","Cleanup complete"]
EOF
k wait --for=condition=complete job/cleanup-job --timeout=120s
k get job cleanup-job
k logs job/cleanup-job
```{{exec}}

**Why this works**

- `completions: 3` tells the Job controller to keep creating pods until three have exited with code 0.
- `parallelism: 1` caps it at one running pod, so the runs happen one after another.
- `restartPolicy: Never` means a failed run is replaced by a **new** pod, and that counts against
  `backoffLimit`. With `OnFailure` the same pod's container is restarted instead.
- `command: ["echo","Cleanup complete"]` runs `echo` directly with one argument, so no shell is needed.
- `k logs job/cleanup-job` picks one of the Job's pods for you.
- `k wait --for=condition=complete` blocks until the Job is done, which is better than watching
  with `-w` in a timed exam.

**Common mistakes**

- `restartPolicy: Always` (the default for pods): the API rejects the Job with
  `Unsupported value: "Always"`.
- Putting `completions` under `spec.template.spec`: it is a **Job** field (`spec.completions`), and
  the API rejects it as an unknown field in the pod spec.
- Trying to change `completions` on an existing Job: the field can't be changed, so
  `k delete job cleanup-job` and recreate it.
- `parallelism: 3`: all three pods run at once. It still completes, but the checker requires `1`.

**Check it yourself**

```plain
k get job cleanup-job -o custom-columns=COMPLETIONS:.spec.completions,PARALLEL:.spec.parallelism,SUCCEEDED:.status.succeeded
k get pods -l job-name=cleanup-job
```{{exec}}

</details>
