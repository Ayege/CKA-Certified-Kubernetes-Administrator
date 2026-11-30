## Done

Reading `k describe node` is the skill here. The "Allocated resources" block shows requests as a
percentage of allocatable — that percentage, not `top`, is what the scheduler cares about. A node
at 5% actual CPU usage but 95% requested will refuse your pod.

Also worth carrying: `Insufficient cpu` in a Pending pod's events means capacity. `didn't match
node selector` or `had untolerated taint` means placement. Different problems, different fixes.
