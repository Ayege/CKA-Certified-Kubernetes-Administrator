## Done

Why ephemeral containers exist: you cannot add a container to a running pod, and you cannot exec
into a distroless image that has no shell. `kubectl debug` sidesteps both without restarting
anything — which matters when the failure you are investigating would disappear on restart.

Cleanup is manual. `node-debugger-*` pods are privileged and stay until you delete them.
