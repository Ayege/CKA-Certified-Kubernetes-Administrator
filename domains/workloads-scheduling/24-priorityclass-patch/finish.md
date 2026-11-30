## Done

Patch paths that come up repeatedly, worth being able to write without thinking:

```plain
# image
k patch deploy X -p '{"spec":{"template":{"spec":{"containers":[{"name":"c","image":"nginx:1.27"}]}}}}'
# replicas
k patch deploy X -p '{"spec":{"replicas":5}}'
# remove one list element
k patch deploy X --type=json -p '[{"op":"remove","path":"/spec/template/spec/tolerations/0"}]'
```{{copy}}

Anything under `spec.template` restarts the pods. Anything above it (like `replicas`) does not. That
is worth knowing before you patch a production deployment during a timed exam.
