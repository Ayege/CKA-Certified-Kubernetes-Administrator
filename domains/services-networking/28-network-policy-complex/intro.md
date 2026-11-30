## 28 — Complex NetworkPolicy

A NetworkPolicy is a firewall rule for pods, written with labels instead of IPs. Pods are open to
everything until some policy **selects** them; from then on, only traffic the policies explicitly
allow gets through. The exam's hard NetworkPolicy questions are multi-namespace: a three-tier app
where each tier may only be reached by the tier in front of it, plus an egress lockdown that quietly
breaks DNS if you forget it.

Setup has already deployed this (namespaces, pods and Services exist and are Running):

| namespace | ns label | pod | pod label | service:port |
|---|---|---|---|---|
| `frontend` | `name=frontend` | `frontend-web` | `tier=frontend` | `frontend-web:80` |
| `backend` | `name=backend` | `backend-api` | `tier=backend` | `backend-api:8080` (pod listens on 8080) |
| `database` | `name=database` | `database-redis` | `tier=database` | `database-redis:6379` |

Target: `frontend → backend:8080` and `backend → database:6379`. Nothing else. DNS keeps working.

**What you will do**

1. Default-deny all ingress in `backend` and `database`.
2. Open exactly the two allowed paths with `namespaceSelector` rules.
3. Lock down egress from `frontend` without breaking DNS.

The terminal waits until setup has finished.

**Grading note.** Enforcement depends on the CNI, and a non-enforcing CNI would let a wrong answer
pass a traffic test. So the checks read your **specs**, the way the exam grader does. Run the
connectivity tests anyway: if they behave as expected, your CNI enforces and you get real feedback
for free.
