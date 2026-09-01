## Done

Native sidecar = `initContainers` entry + `restartPolicy: Always`. It is guaranteed to start first
and to be torn down last, which is exactly why log shippers and proxies belong there.
