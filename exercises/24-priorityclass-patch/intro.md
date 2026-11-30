## 24 — PriorityClass via kubectl patch

This exercise practises two skills at once: priority classes, and **patching a nested field in a
live object** with `kubectl patch`.

`priorityClassName` is a **pod** field. On a Deployment it lives at
`spec.template.spec.priorityClassName`, inside the pod template, not at `spec.priorityClassName`.
Patching the wrong level is the most common way this goes wrong. Strategic merge patch rejects an
unknown field, but a hand-edited file or a different patch type can leave you with a Deployment
that looks patched and isn't.

Three patch types, and when to use each:

| type | use when |
|---|---|
| `strategic` (default) | merging into a known Kubernetes field. Lists of containers merge by `name`. Usually what you want. |
| `merge` | plain JSON merge. Lists are **replaced** wholesale. |
| `json` | you need a precise `op`/`path`, e.g. removing one list element by index |

### What you will do

1. Create a PriorityClass and a Deployment without it, then patch the class in and confirm the new
   pod picked it up.
2. Create a second Deployment with no class and compare the two pods' priorities.

The terminal waits until setup finishes. Namespace `exercise-24` is pre-created.
