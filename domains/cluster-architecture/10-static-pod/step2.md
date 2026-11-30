## Task

See for yourself why the API server can't remove a static pod, then remove it the right way.

1. From **controlplane**, run `k delete pod static-web-node01` and watch what happens.
2. Remove the static pod for good, so `static-web-node01` disappears and stays gone.

<details><summary>What the checker verifies</summary>

- Pod `static-web-node01` no longer exists in the API (it waits about 25 seconds)
- `/etc/kubernetes/manifests/static-web.yaml` no longer exists on `node01`
- `k get nodes` still works

</details>

<details><summary>Hint</summary>

The mirror pod is only a reflection. The source of truth is a file on node01, and the kubelet
recreates the mirror whenever it's deleted.

Docs: [Create static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/).

</details>

<details><summary>Solution</summary>

```plain
k delete pod static-web-node01
sleep 10; k get pods -o wide
```{{exec}}

It comes straight back, because the kubelet re-registered the mirror from the file. Remove the
file on **node01**:

```plain
ssh node01 'rm -f /etc/kubernetes/manifests/static-web.yaml'
sleep 15; k get pods -o wide
```{{exec}}

**Why this works**

- `kubectl delete` removes only the mirror object. The kubelet still has the manifest, so it
  recreates the mirror within seconds. The container may not even restart.
- Deleting the manifest tells the kubelet to stop the pod and withdraw its mirror. That's the only
  real delete.
- Editing the file works the same way: change the image in the manifest and the kubelet replaces
  the pod.

**Common mistakes**

- Deleting the mirror pod repeatedly, or with `--force`. It keeps coming back.
- Removing a file on controlplane instead of node01. Nothing changes.
- Moving the file into another directory **inside** the manifests path. The kubelet still finds it.
  Move it somewhere else, such as `/root`, or delete it.

**Check it yourself**

```plain
k get pods -o wide
ssh node01 'ls /etc/kubernetes/manifests/'
```{{exec}}

</details>
