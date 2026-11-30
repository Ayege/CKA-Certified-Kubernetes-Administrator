## 06 — Deployment Rollout & Rollback

A Deployment replaces its pods gradually when you change the pod template (for example the image).
Each change to the template creates a new **revision**, backed by a new ReplicaSet, and Kubernetes
keeps the old ReplicaSets so you can roll back. Two settings control how aggressive a rolling update
is: `maxSurge` (how many extra pods may exist during the update) and `maxUnavailable` (how many may
be missing). With `maxUnavailable: 0`, a broken image can never take the app down: the old pods stay
until the new ones are ready.

The exam trap: `kubectl rollout status` waits until the rollout converges, and a broken rollout never
does. If it has not finished within about 30 seconds, press Ctrl-C and look at the pods.

**What you will do**

1. Make the update strategy zero-downtime, then roll out a new image.
2. Roll out a broken image, find the last good revision, and roll back to it by number.

The terminal waits until setup finishes. Setup pre-creates namespace `exercise-06` with Deployment
`web` (3 replicas, image `nginx:1.25`, container name `nginx`).
