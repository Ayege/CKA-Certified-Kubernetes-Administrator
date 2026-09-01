## Task

Job `cleanup-job` in the **default** namespace:

- image `busybox:1.37`, command `echo "Cleanup complete"`
- `completions: 3`, `parallelism: 1` — three runs, one at a time

Wait for `3/3`, then read the logs from one of its pods.

<details><summary>Hint</summary>

`k create job cleanup-job --image=busybox:1.37 $do -- echo "Cleanup complete" > job.yaml`, then add
the two fields. `kubectl create job` cannot set completions directly.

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
k get job cleanup-job -w
k logs job/cleanup-job
```{{exec}}

</details>
