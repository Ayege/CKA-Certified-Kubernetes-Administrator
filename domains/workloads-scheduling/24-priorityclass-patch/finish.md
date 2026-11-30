## Done

Takeaways:

- `priorityClassName` is a pod field. On a Deployment, patch it at `spec.template.spec`.
- Anything under `spec.template` triggers a rollout and restarts the pods. Fields above it, such as
  `replicas`, do not. Know this before patching something important in a timed exam.
- Priority is resolved when a pod is created. Check the **pod's** `.spec.priority`, not the Deployment.
- A pod without a class gets priority `0`, unless a `globalDefault` class exists.
- Use the default strategic merge for most patches, and `--type=json` when you need to remove or
  replace one list element by index.

Patch paths worth being able to write without thinking:

```plain
# priority class
k patch deploy X -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
# image (strategic merge matches the container by name)
k patch deploy X -p '{"spec":{"template":{"spec":{"containers":[{"name":"c","image":"nginx:1.27"}]}}}}'
# replicas
k patch deploy X -p '{"spec":{"replicas":5}}'
# remove one list element
k patch deploy X --type=json -p '[{"op":"remove","path":"/spec/template/spec/tolerations/0"}]'
```{{copy}}

### Docs

- [Update API Objects in Place Using kubectl patch](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/update-api-object-kubectl-patch/)
- [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/)
- [kubectl patch](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_patch/)
