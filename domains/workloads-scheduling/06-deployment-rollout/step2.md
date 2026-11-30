## Task

Someone pushes a release with an image tag that does not exist. Your job is to spot it and return
the service to the known-good version, chosen by revision number.

On Deployment `web` in namespace `exercise-06`:

1. Set the image of container `nginx` to `nginx:9.9.9-does-not-exist` and watch the pods
2. Find the revision number whose image was `nginx:1.27`
3. Roll back **to that specific revision** with `--to-revision`, not a bare `undo`
4. Confirm all 3 replicas are available again

<details><summary>What the checker verifies</summary>

- Deployment `web` exists in `exercise-06`
- Its image is `nginx:1.27` again, not the `9.9.9` tag
- 3 replicas are available and 0 are unavailable
- No pod in the namespace still runs the broken image
- `rollout history` shows at least 3 revisions (the bad rollout and the rollback happened)

</details>

<details><summary>Hint</summary>

`k rollout history deploy/web` lists revisions; add `--revision=<n>` to see one revision's image.
`k rollout undo deploy/web --to-revision=<n>` targets it.
Docs: [Deployments: Rolling Back a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-06 set image deploy/web nginx=nginx:9.9.9-does-not-exist
k -n exercise-06 get pods
k -n exercise-06 rollout history deploy/web
k -n exercise-06 rollout history deploy/web --revision=2
k -n exercise-06 rollout undo deploy/web --to-revision=2
k -n exercise-06 rollout status deploy/web --timeout=120s
```{{exec}}

If you followed step 1 exactly, the revisions are 1 = `nginx:1.25`, 2 = `nginx:1.27`,
3 = the broken tag. Use `--revision=<n>` to confirm before undoing if your numbers differ.

**Why this works**

- The broken image makes the new pod sit in `ErrImagePull` / `ImagePullBackOff`. Because
  `maxUnavailable` is `0`, the three old pods are never removed, so the service stays up the whole
  time.
- `rollout history --revision=2` prints that revision's pod template, so you can confirm the image
  before acting.
- `undo --to-revision=2` copies revision 2's template back into the Deployment. That becomes a new
  revision (4), and revision 2 disappears from the list because its template is now the current
  one.
- The stuck pod from the broken ReplicaSet is scaled away once the rollback completes.

**Common mistakes**

- Bare `rollout undo`: it goes back exactly one revision. That works here by luck, but on the exam
  the previous revision is often not the one the question asks for.
- Waiting on `rollout status` after setting the broken image: it never finishes. Ctrl-C and look at
  `get pods`.
- Guessing the revision number without checking `--revision=<n>`: a typo in step 1 can shift the
  numbers.
- Deleting the stuck pods by hand: the ReplicaSet recreates them until the template is fixed.

**Check it yourself**

```plain
k -n exercise-06 get deploy web -o wide
k -n exercise-06 rollout history deploy/web
```{{exec}}

</details>
