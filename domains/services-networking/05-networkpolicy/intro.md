## 05 — NetworkPolicy Basics

By default every pod can talk to every other pod. A **NetworkPolicy** selects a set of pods and
restricts their traffic: once a pod is selected for `Ingress`, only the incoming traffic you list is
allowed; once it is selected for `Egress`, only the outgoing traffic you list is allowed. Everything
else is dropped. Policies are additive, and they only take effect if the cluster's CNI plugin
enforces them.

This exercise starts simple: one namespace, three pods, one policy.

**What you will do**

1. Write a policy that lets only the frontend reach the backend on port 80, and lets the backend
   still resolve DNS.

The terminal waits until setup finishes. Setup pre-creates namespace `exercise-05` with pods
`frontend`, `backend` and `attacker` (all `nginx:1.27`) and a Service `backend` on port 80.

**Grading note.** Enforcement depends on the CNI, and a non-enforcing CNI would let a wrong answer
pass a traffic test. So the checks read your **policy spec**, the way the exam grader does. Run the
`curl` tests anyway: if they behave as described, your CNI enforces and you get real feedback free.
