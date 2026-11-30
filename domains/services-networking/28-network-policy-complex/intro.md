## 28 — Complex NetworkPolicy

Already deployed:

| namespace | ns label | pod | pod label | service:port |
|---|---|---|---|---|
| `frontend` | `name=frontend` | `frontend-web` | `tier=frontend` | `frontend-web:80` |
| `backend` | `name=backend` | `backend-api` | `tier=backend` | `backend-api:8080` |
| `database` | `name=database` | `database-redis` | `tier=database` | `database-redis:6379` |

Target: `frontend → backend:8080` and `backend → database:6379`. Nothing else. DNS keeps working.

**Grading note.** Enforcement depends on the CNI, so a non-enforcing CNI would let a wrong answer
pass a traffic test. The checks read your **specs**, the way the exam grader does. Run the `curl`
tests anyway — if they behave as expected, your CNI enforces and you get real feedback free.
