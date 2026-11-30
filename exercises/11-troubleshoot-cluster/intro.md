## 11 — Troubleshoot Cluster

This cluster arrives **broken**. It has two nodes: `controlplane` (where your terminal starts) and
`node01` (reach it with `ssh node01`). One of them is not doing its job.

Troubleshooting is the largest domain on the CKA (30%), and node problems are its most common
form. The skill being tested isn't knowing the answer in advance. It's following a diagnostic
order that leads you to the cause quickly: **which node → which condition → why**.

Be warned: on the broken node, `systemctl restart kubelet` will succeed and the service will
report `active (running)`, yet the node won't recover. When a restart "works" but the symptom
persists, the process started and is failing at its job. Read its logs, not its status.

**What you will do**

1. Find the broken node, find the cause, fix it, and leave everything else healthy

The terminal waits until setup finishes breaking things. After that, give the node about 60
seconds to be reported unhealthy. Start when `k get nodes` shows a node as `NotReady`.
