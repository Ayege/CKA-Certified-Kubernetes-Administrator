## Done

The flags exist because drain refuses to guess:

- `--ignore-daemonsets` — DaemonSet pods cannot be evicted meaningfully, they would just come back.
- `--delete-emptydir-data` — you are confirming that ephemeral data is expendable.
- `--force` — deletes bare pods that nothing manages, which will **not** come back.

Uncordoning does not move anything back. Existing pods stay where they are; only new scheduling
uses the node.
