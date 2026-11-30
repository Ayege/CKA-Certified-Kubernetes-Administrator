## Task

1. Delete `storage-consumer`, create a new pod `storage-consumer-2` using the **same** PVC, and
   confirm your file is still there
2. Then delete the PVC and check the PV's status

<details><summary>Hint</summary>

With `Retain`, the PV does **not** go back to `Available`. It goes to `Released` and stays there,
holding your data, until an admin clears `spec.claimRef` by hand. That is the safety behaviour the
policy exists for.

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-12 delete pod storage-consumer
k -n exercise-12 run storage-consumer-2 --image=busybox:1.36 --overrides='
{"spec":{"containers":[{"name":"app","image":"busybox:1.36","command":["sleep","3600"],
"volumeMounts":[{"name":"d","mountPath":"/data"}]}],
"volumes":[{"name":"d","persistentVolumeClaim":{"claimName":"my-pvc"}}]}}' --command -- sleep 3600
k -n exercise-12 wait --for=condition=Ready pod/storage-consumer-2 --timeout=90s
k -n exercise-12 exec storage-consumer-2 -- cat /data/test.txt
k -n exercise-12 delete pvc my-pvc
k get pv my-pv
```{{exec}}

</details>
