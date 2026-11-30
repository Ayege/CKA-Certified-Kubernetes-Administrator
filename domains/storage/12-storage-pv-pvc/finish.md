## Done

Your Pending-PVC triage list, fastest first:

1. `k describe pvc <name>` — the events name the actual problem.
2. Compare `storageClassName` character by character. Unset and `""` are different things.
3. Check capacity and access modes actually match an available PV.

And remember what each reclaim policy does when the claim goes away: `Retain` → `Released`, data
kept, manual cleanup. `Delete` → PV and backing storage both removed.
