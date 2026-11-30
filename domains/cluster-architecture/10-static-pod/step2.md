## Task

1. Run `k delete pod static-web-node01` and watch what happens
2. Then remove it for good

<details><summary>Solution</summary>

```plain
k delete pod static-web-node01
k get pods -o wide
```{{exec}}

It comes straight back — the kubelet recreated it from the file. The real fix:

```plain
ssh node01 'rm -f /etc/kubernetes/manifests/static-web.yaml'
k get pods -o wide
```{{exec}}

</details>
