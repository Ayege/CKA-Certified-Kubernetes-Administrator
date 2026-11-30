## 17 — kubectl debug

`kubectl debug` gets you tools where there are none. Many production images are distroless (no shell,
no `ps`, no `curl`), and you cannot add a container to a running pod. `kubectl debug` gets around
both, without restarting anything. That matters when the failure would disappear on restart.

It has three modes, and exam questions usually want a specific one:

| goal | command shape |
|---|---|
| tools inside a **running** pod (ephemeral container) | `k debug -it <pod> --image=busybox --target=<container>` |
| a modified **copy** of a pod (new image/command) | `k debug <pod> --copy-to=<new> --set-image=...` |
| a shell on the **node** | `k debug node/<node> -it --image=busybox` |

`--target` is what shares the process namespace with the app container. Without it, your debug
container sees only its own PID 1, and you would wrongly conclude the app is dead.

**What you will do**

1. Attach an ephemeral busybox container to a running nginx pod and see nginx's processes
2. Open a shell on the node with `kubectl debug node/...` and inspect the kubelet from there

The terminal waits until setup has finished. Setup creates namespace `exercise-17`.
