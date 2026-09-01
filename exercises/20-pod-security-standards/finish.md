## Done

What `restricted` demands, which is what that rejection message spells out: no privilege escalation,
run as non-root, drop `ALL` capabilities, and a seccomp profile of `RuntimeDefault`. Meeting all
four is what a "make this pod compliant" question is asking for.

Two practical notes:

- Labels apply at **admission**. Labelling a namespace does not evict pods already running in it.
- `warn` is the safe way to roll this out — you see what would break before anything does.
