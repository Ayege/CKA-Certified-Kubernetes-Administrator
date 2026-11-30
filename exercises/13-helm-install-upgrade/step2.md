## Task

The upgrade to 3 replicas turned out to be a mistake. Roll release `web` in namespace `exercise-13`
back to **revision 1**, then confirm the values and the running pod count are back to 2.

<details><summary>What the checker verifies</summary>

- `helm get values web` shows `replicaCount: 2`
- `helm history web` has at least 3 entries (the rollback is recorded as a new revision)
- The latest history entry's description contains `Rollback`
- The release status is `deployed`
- The Deployment(s) in `exercise-13` have 2 available pods in total

</details>

<details><summary>Hint</summary>

`helm history` lists the revision numbers. `helm rollback -h` shows the syntax: release name, then
the revision to return to. Do not use `kubectl rollout undo`: it would change the pods but leave
Helm's values at 3.
Docs: [helm rollback](https://helm.sh/docs/helm/helm_rollback/), [helm history](https://helm.sh/docs/helm/helm_history/).

</details>

<details><summary>Solution</summary>

```plain
helm history web -n exercise-13
helm rollback web 1 -n exercise-13
helm history web -n exercise-13
k -n exercise-13 get pods
```{{exec}}

**Why this works**

- `helm rollback web 1` takes the stored manifest and values of revision 1 and applies them again.
- The rollback does **not** rewind the counter. It creates revision 3, whose description reads
  `Rollback to 1`. History is append-only, so you can always see what happened.
- Because Helm made the change, `helm get values` and the Deployment agree again (both 2).

**Common mistakes**

- Using `kubectl rollout undo deploy/...`: the pod spec changes, but Helm still records
  `replicaCount: 3`, and the next `helm upgrade` silently reverts your fix.
- Rolling back to the wrong number: revision 2 is the upgrade you are trying to undo.
- Leaving out `-n exercise-13`: `Error: release: not found`.

**Check it yourself**

```plain
helm history web -n exercise-13
helm get values web -n exercise-13
k -n exercise-13 get deploy
```{{exec}}

</details>
