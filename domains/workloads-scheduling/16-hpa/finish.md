## Done

Debugging `<unknown>` in the TARGETS column, in order:

1. Is metrics-server running and healthy? `k top pods` is the fast check.
2. Does the container have a CPU **request**? `Utilization` is a percentage *of the request* — with
   no request there is nothing to take a percentage of.
3. Right namespace, right `scaleTargetRef.name`?

Scale-up is fast, scale-down is slow on purpose — a 5-minute stabilisation window by default, so
the replica count does not flap.
