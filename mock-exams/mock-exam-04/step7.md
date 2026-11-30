### Q7 — 5 points · Workloads & Scheduling

The cluster has user-defined PriorityClasses alongside the built-in `system-*` ones. The Deployment
`busybox-logger` runs in namespace `priority`.

1. Create a PriorityClass `high-priority` for user workloads. Its value must be **exactly one less**
   than the highest existing user-defined PriorityClass
2. Patch `busybox-logger` so its pods use `high-priority`

---

Press **Check** to record your answer, or skip ahead and come back. Nothing is revealed until you submit. Run `remaining` for your clock.
