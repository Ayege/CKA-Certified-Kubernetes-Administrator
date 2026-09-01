## Task

Roll the release back to revision 1 and confirm the replica count returns to 2.

<details><summary>Solution</summary>

```plain
helm history web -n exercise-13
helm rollback web 1 -n exercise-13
helm history web -n exercise-13
k -n exercise-13 get pods
```{{exec}}

</details>
