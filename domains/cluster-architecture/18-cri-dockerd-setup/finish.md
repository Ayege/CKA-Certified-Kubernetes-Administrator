## Done

`crictl` is your lifeline when the API server is down — but only if `/etc/crictl.yaml` is configured,
otherwise every command emits deprecation noise and may pick the wrong socket. Set it up *before*
you need it.

Sockets worth recognising on sight:

| runtime | endpoint |
|---|---|
| containerd | `unix:///run/containerd/containerd.sock` |
| CRI-O | `unix:///run/crio/crio.sock` |
| cri-dockerd | `unix:///run/cri-dockerd.sock` |

The kubelet's actual flags live in `/var/lib/kubelet/kubeadm-flags.env` — that file is the source of
truth, not any guide.
