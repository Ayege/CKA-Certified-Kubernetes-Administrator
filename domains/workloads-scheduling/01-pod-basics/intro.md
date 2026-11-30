## 01 — Pod Basics

A Pod is the smallest thing Kubernetes runs: one or more containers that share a network identity
and can share volumes. Almost every exam task creates or edits one, so how fast you can produce a
correct Pod manifest sets your pace for the whole exam.

The habit this drills: **generate YAML, edit it, apply it.** `kubectl run` cannot set resource
requests or limits, so let it write the skeleton (`--dry-run=client -o yaml`), add the missing
fields in vim, then apply. That is much faster than typing YAML from memory.

**What you will do**

1. Create a Pod with labels and resource requests/limits in a specific namespace.
2. Change its labels in place and read its IP, without recreating it.

The terminal waits until setup finishes. Namespace `exercise-01` is pre-created, and the aliases
`k`, `kn`, `$do` (`--dry-run=client -o yaml`) and `$now` (`--force --grace-period=0`) are installed.
If an alias is missing, run `source ~/.bashrc`.
