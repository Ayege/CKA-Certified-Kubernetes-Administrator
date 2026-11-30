## 23 — Resource Requests Tuning

A Deployment `sized-app` in namespace `exercise-23` wants 3 replicas, and none of them will
schedule. Your job is to find out why from what the cluster tells you, work out what will actually
fit, and fix it.

The concept underneath: **requests** decide where a pod can be scheduled, and **limits** decide
throttling and OOM kills at runtime. The scheduler places a pod only on a node with enough
*unrequested* capacity, measured against the node's **allocatable** resources, not its actual usage.
Reading `kubectl describe node` and a Pending pod's events quickly is a core troubleshooting skill
on the exam.

### What you will do

1. Measure the cluster's allocatable CPU, choose a per-pod CPU request that lets 3 replicas fit,
   and record both in a ConfigMap.
2. Change the Deployment's requests so all 3 replicas run.

The terminal waits until setup finishes. Setup pre-creates namespace `exercise-23` and the
`sized-app` Deployment, which is **deliberately broken**: its pods sit in Pending. This is a
2-node cluster.

Start here:

```plain
k -n exercise-23 get pods
k -n exercise-23 describe pod | grep -A5 Events
```{{copy}}
