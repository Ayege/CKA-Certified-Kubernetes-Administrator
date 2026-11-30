## 23 — Resource Requests Tuning

A deployment `sized-app` in `exercise-23` wants 3 replicas and none of them will schedule. The
requests were guessed rather than measured.

The distinction that matters: **requests** drive scheduling, **limits** drive throttling and OOM
kills. A pod stuck Pending is always a requests problem — the scheduler is looking for a node with
enough *unrequested* capacity, and existing pods have already reserved theirs.

Start here:

```plain
k -n exercise-23 get pods
k -n exercise-23 describe pod | grep -A5 Events
```{{copy}}
