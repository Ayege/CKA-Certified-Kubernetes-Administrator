## Done

Pending-PVC triage, fastest first:

1. `k get sc <name> -o jsonpath='{.volumeBindingMode}'` — WaitForFirstConsumer? Then it is waiting
   for a pod and nothing is wrong.
2. `k describe pvc <name>` — the events name the real problem.
3. Compare `storageClassName` on PVC and PV character by character.
4. Check capacity and access modes actually match.
