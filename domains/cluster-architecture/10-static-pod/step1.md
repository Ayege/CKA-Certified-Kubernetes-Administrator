## Task

Run a pod on `node01` that the kubelet keeps alive even if the API server is unavailable.

1. On **node01**, find the kubelet's static pod directory.
2. Create a static pod manifest there for a pod named `static-web`, namespace `default`:
   - image `nginx:1.27`
   - `containerPort: 80`
3. From **controlplane**, confirm `k get pods -o wide` shows `static-web-node01` `Running` on `node01`.

<details><summary>What the checker verifies</summary>

- Pod `static-web-node01` exists in `default` (it waits about 50 seconds for it to appear)
- It runs on `node01`
- Its first container's image contains `nginx:1.27`
- Its first container exposes `containerPort: 80`
- Its owner is the `Node`, which proves it's a genuine static pod and not one created with `kubectl`
- It's `Running`

</details>

<details><summary>Hint</summary>

```plain
ssh node01
grep staticPodPath /var/lib/kubelet/config.yaml
```{{copy}}

Write a normal Pod manifest into that directory. `k run static-web --image=nginx:1.27 --port=80 $do`
on controlplane generates one you can paste. Give the kubelet about 20 seconds after you write the file.

Docs: [Create static Pods](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/).

</details>

<details><summary>Solution</summary>

Write the manifest on **node01** over ssh, then check from **controlplane**:

```plain
ssh node01 'grep staticPodPath /var/lib/kubelet/config.yaml'
ssh node01 'cat > /etc/kubernetes/manifests/static-web.yaml <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: static-web
spec:
  containers:
  - name: web
    image: nginx:1.27
    ports:
    - containerPort: 80
EOF'
sleep 20; k get pods -o wide | grep static-web
```{{exec}}

**Why this works**

- On kubeadm nodes, `staticPodPath` is `/etc/kubernetes/manifests`. The kubelet scans it every few
  seconds and starts any pod manifest it finds, with no API call involved.
- The kubelet then registers a **mirror pod** with the API server so `kubectl` can see it. It
  appends `-<nodeName>` to the name and sets the owner to the Node object.
- No `namespace` means `default`, which is where the checker looks.

**Common mistakes**

- Writing the file on **controlplane** instead of node01. A pod `static-web-controlplane` appears
  and the "runs on node01" check fails.
- Creating the pod with `k run` or `k apply`. It runs, but it's a normal pod named `static-web`, and
  the checker can't find `static-web-node01`.
- Guessing the directory. Always read `staticPodPath`, because exam clusters sometimes move it.
- A YAML indentation error. The kubelet silently ignores the file, so check with
  `ssh node01 journalctl -u kubelet | tail`.

**Check it yourself**

```plain
k get pod static-web-node01 -o wide
k get pod static-web-node01 -o jsonpath='{.metadata.ownerReferences[0].kind}{"\n"}'
```{{exec}}

</details>
