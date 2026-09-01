## Task

Generate load against `load-svc` until the HPA scales `load-app` **above 1 replica**, then confirm
the HPA reports a real (non-`<unknown>`) CPU percentage.

<details><summary>Hint</summary>

```plain
k -n exercise-16 run loader --image=busybox:1.36 --restart=Never -- \
  /bin/sh -c "while true; do wget -q -O- http://load-svc; done"
```{{copy}}

Then watch. Scale-up takes 30–90 seconds; the HPA polls every 15s and needs a stable reading.

```plain
k -n exercise-16 get hpa -w
```{{copy}}

</details>

<details><summary>Solution</summary>

```plain
for i in 1 2 3; do
  k -n exercise-16 run loader-$i --image=busybox:1.36 --restart=Never -- \
    /bin/sh -c "while true; do wget -q -O- http://load-svc; done"
done
k -n exercise-16 get hpa -w
```{{exec}}

Ctrl-C once replicas climb. Clean up with `k -n exercise-16 delete pod -l run` when done.

</details>
