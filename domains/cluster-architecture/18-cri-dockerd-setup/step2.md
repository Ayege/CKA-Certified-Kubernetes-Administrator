## Task

Still on `node01`, work out **which runtime the kubelet is actually using** and prove it:

1. Find the `--container-runtime-endpoint` the kubelet was started with
2. Confirm the socket file exists
3. Configure `crictl` so it stops printing endpoint warnings, by writing
   `/etc/crictl.yaml` with the correct `runtime-endpoint`
4. Run `crictl info` and `crictl ps` successfully

<details><summary>Hint</summary>

kubeadm writes the kubelet's flags to `/var/lib/kubelet/kubeadm-flags.env`. The endpoint is a
`unix://` path.

</details>

<details><summary>Solution</summary>

```plain
ssh node01 'cat /var/lib/kubelet/kubeadm-flags.env
EP=$(grep -o "unix://[^ \"]*" /var/lib/kubelet/kubeadm-flags.env | head -1)
echo "endpoint: $EP"
ls -l ${EP#unix://}
cat > /etc/crictl.yaml <<EOF
runtime-endpoint: $EP
image-endpoint: $EP
timeout: 10
EOF
crictl info | head -5
crictl ps'
```{{exec}}

</details>
