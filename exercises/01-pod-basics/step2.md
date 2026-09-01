## Task

Without deleting or recreating the pod:

1. Add label `version=v1`
2. Remove label `tier`
3. Print the pod IP

<details><summary>Solution</summary>

```plain
k label pod web -n exercise-01 version=v1
k label pod web -n exercise-01 tier-
k get pod web -n exercise-01 -o wide
```{{exec}}

</details>
