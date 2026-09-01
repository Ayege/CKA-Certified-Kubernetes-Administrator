## 22 — PriorityClass & Preemption

PriorityClass is cluster-scoped. Higher `value` wins. `preemptionPolicy` decides what happens when
a high-priority pod cannot fit:

- `PreemptLowerPriority` (default) — evict lower-priority pods to make room
- `Never` — wait politely in Pending

Preemption is not scheduling preference. It is *eviction*. A pod that was Running gets terminated
so another can start, and the second step here makes that happen for real.
