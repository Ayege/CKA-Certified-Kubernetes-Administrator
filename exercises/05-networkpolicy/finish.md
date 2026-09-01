## Done

Ingress is evaluated at the destination, egress at the source. If either side denies, the packet
dies — a perfect ingress rule is useless when the sender has default-deny egress with no exception.

And the moment a pod is selected by any egress policy, its DNS is denied unless you say otherwise.
