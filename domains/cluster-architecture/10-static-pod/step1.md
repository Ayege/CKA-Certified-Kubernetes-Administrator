## Task

On **node01**, create a static pod named `static-web`:

- image `nginx:1.27`
- container port 80

Then confirm it appears in `k get pods` from the control plane.

<details><summary>Hint</summary>

```plain
ssh node01
grep staticPodPath /var/lib/kubelet/config.yaml
```{{copy}}

Give the kubelet ~20 seconds after you write the file.

</details>

<details><summary>Solution</summary>

```plain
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
k get pods -o wide | grep static-web
```{{exec}}

</details>
