## 24 — PriorityClass via kubectl patch

Two skills at once: priority classes, and **patching a nested field in a live object**.

`priorityClassName` lives at `spec.template.spec.priorityClassName` — inside the pod template, not
on the Deployment. Patching the wrong level is the most common way this goes wrong, and the API
accepts it silently as an unknown field in some patch types.

Three patch types, and which to reach for:

| type | use when |
|---|---|
| `strategic` (default) | merging into a known Kubernetes field — usually what you want |
| `merge` | plain JSON merge, replaces whole lists |
| `json` | you need a precise `op`/`path`, e.g. removing one list element |
