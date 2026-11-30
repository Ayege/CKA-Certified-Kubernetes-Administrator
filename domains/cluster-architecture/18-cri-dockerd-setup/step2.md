## Task

Still on **`node01`**, find out which container runtime the kubelet actually uses, and set up
`crictl` to talk to that same runtime.

1. Find the container runtime endpoint the kubelet is configured with
2. Confirm that the socket file exists on node01
3. Write `/etc/crictl.yaml` on node01 with `runtime-endpoint:` set to that **same** endpoint
   (a `unix://` path), so `crictl` stops guessing and printing warnings
4. Run `crictl info` and `crictl ps` successfully on node01

Do not change the kubelet's configuration. node01 must stay `Ready`.

<details><summary>What the checker verifies</summary>

- `/etc/crictl.yaml` exists on node01
- Its `runtime-endpoint` is a `unix://` path
- A socket file exists at that path on node01
- If the endpoint is set in `/var/lib/kubelet/kubeadm-flags.env`, your endpoint matches it exactly
- `crictl info` succeeds on node01
- `crictl ps` succeeds on node01
- node01 is still `Ready`

</details>

<details><summary>Hint</summary>

kubeadm records kubelet flags in `/var/lib/kubelet/kubeadm-flags.env` (look for
`--container-runtime-endpoint`). On newer versions the setting lives in the kubelet config file
instead, `/var/lib/kubelet/config.yaml`, as `containerRuntimeEndpoint`. `ps aux | grep kubelet` also
shows the flags the kubelet is running with. `crictl config --help` shows the config keys.
Docs: [Debugging Kubernetes nodes with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/),
[Find Out What Container Runtime is Used on a Node](https://kubernetes.io/docs/tasks/administer-cluster/migrating-from-dockershim/find-out-runtime-you-use/).

</details>

<details><summary>Solution</summary>

Run from **controlplane**. The quoted script runs on node01:

```plain
ssh node01 '
cat /var/lib/kubelet/kubeadm-flags.env
grep -i containerRuntimeEndpoint /var/lib/kubelet/config.yaml
EP=$(grep -o "unix://[^ \"]*" /var/lib/kubelet/kubeadm-flags.env | head -1)
[ -z "$EP" ] && EP=$(awk "/containerRuntimeEndpoint/ {print \$2}" /var/lib/kubelet/config.yaml)
[ -z "$EP" ] && EP=unix:///run/containerd/containerd.sock
case "$EP" in unix://*) ;; *) EP="unix://$EP" ;; esac
echo "endpoint: $EP"
ls -l "${EP#unix://}"
printf "runtime-endpoint: %s\nimage-endpoint: %s\ntimeout: 10\n" "$EP" "$EP" > /etc/crictl.yaml
cat /etc/crictl.yaml
crictl info | head -5
crictl ps'
```{{exec}}

**Why this works**

- The kubelet's runtime endpoint is the source of truth. It is either a flag in `kubeadm-flags.env`
  or `containerRuntimeEndpoint` in `/var/lib/kubelet/config.yaml`, depending on the Kubernetes
  version. The script checks both, then falls back to the containerd default.
- `ls -l` on the path (without `unix://`) shows a socket (`s` at the start of the permissions),
  which proves the runtime is listening there.
- `/etc/crictl.yaml` is where `crictl` reads its default endpoints. Without it, crictl tries a list
  of known sockets and prints a deprecation warning for each one.
- Using the *same* endpoint as the kubelet means `crictl ps` shows exactly the containers the
  kubelet is managing.

**Common mistakes**

- Writing `/etc/crictl.yaml` on controlplane: node01's crictl is unchanged, and the checker fails.
- Leaving out the `unix://` scheme: crictl may still work, but the endpoint won't match the
  kubelet's, and the check fails.
- Copying a socket path from a guide (for example `/run/cri-dockerd.sock`) instead of reading it
  from the node: `crictl info` fails with `connect: no such file or directory`.
- Editing the kubelet's endpoint "to match": the node goes `NotReady`.

**Check it yourself**

```plain
ssh node01 'cat /etc/crictl.yaml; crictl info >/dev/null && echo crictl-ok; crictl ps | head -5'
k get node node01
```{{exec}}

</details>
