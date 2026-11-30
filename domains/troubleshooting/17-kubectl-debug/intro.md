## 17 — kubectl debug

Three distinct modes, and questions usually want a specific one:

| goal | command shape |
|---|---|
| tools inside a **running** pod | `k debug -it <pod> --image=busybox --target=<container>` |
| change the command / image safely | `k debug <pod> --copy-to=<new> --set-image=...` |
| shell on the **node** | `k debug node/<node> -it --image=busybox` |

`--target` is what shares the process namespace. Without it your debug container sees only its own
PID 1, and you will wrongly conclude the app is dead.
