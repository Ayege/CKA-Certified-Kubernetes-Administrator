## Task

You need one set of manifests that can be deployed to several environments. Build a base and a
staging overlay, then deploy staging. Namespace `exercise-14` already exists, and so does the
directory `/root/kustomize-lab`.

Create these files under `/root/kustomize-lab`:

```
base/
  deployment.yaml      # Deployment `app`, image `nginx:1.27`, 1 replica
  service.yaml         # ClusterIP Service `app-svc`, port 80, selecting the app pods
  kustomization.yaml   # lists both files as resources
overlays/staging/
  kustomization.yaml   # uses ../../base; namespace `exercise-14`; replicas 3; common label env=staging
```

1. Write the four files above. Leave `namespace` out of the base manifests: the overlay sets it.
2. Apply the staging overlay with `kubectl apply -k`
3. The result: Deployment `app` in `exercise-14` with 3 running pods, each labelled `env=staging`,
   plus Service `app-svc`

<details><summary>What the checker verifies</summary>

- All four files exist at the paths above
- `kubectl kustomize overlays/staging` renders without errors
- Deployment `app` exists in `exercise-14` with `replicas: 3`
- Its container image is `nginx:1.27`
- The pod template carries the label `env=staging`
- Service `app-svc` exists in `exercise-14`
- 3 replicas are available
- Exactly 3 pods in `exercise-14` match the selector `env=staging`

</details>

<details><summary>Hint</summary>

A `kustomization.yaml` is just a list of `resources:` plus transformers. In the overlay, `resources`
points at `../../base`, `namespace:` sets the namespace on everything, `replicas:` takes a
`name` + `count` pair, and `labels:` (with `includeSelectors: true`) adds a common label. Older
kustomize versions use `commonLabels:`, and both are accepted.
Docs: [Declarative Management of Kubernetes Objects Using Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/)
(see "Bases and Overlays").

</details>

<details><summary>Solution</summary>

```plain
mkdir -p /root/kustomize-lab/base /root/kustomize-lab/overlays/staging
cd /root/kustomize-lab

cat > base/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata: {name: app}
spec:
  replicas: 1
  selector:
    matchLabels: {app: app}
  template:
    metadata:
      labels: {app: app}
    spec:
      containers:
      - {name: nginx, image: nginx:1.27}
EOF

cat > base/service.yaml <<'EOF'
apiVersion: v1
kind: Service
metadata: {name: app-svc}
spec:
  selector: {app: app}
  ports: [{port: 80, targetPort: 80}]
EOF

cat > base/kustomization.yaml <<'EOF'
resources:
- deployment.yaml
- service.yaml
EOF

cat > overlays/staging/kustomization.yaml <<'EOF'
namespace: exercise-14
resources:
- ../../base
replicas:
- name: app
  count: 3
labels:
- pairs:
    env: staging
  includeSelectors: true
EOF

k kustomize overlays/staging
k apply -k overlays/staging
```{{exec}}

**Why this works**

- The base manifests have no namespace. That keeps them reusable, and the overlay's `namespace:`
  stamps `exercise-14` onto every resource it renders.
- `resources: [../../base]` pulls in the base by directory. Kustomize reads the base's own
  `kustomization.yaml` to find the files.
- `replicas:` is a built-in transformer that matches the Deployment by name and overrides
  `spec.replicas`, so no patch file is needed.
- `labels` with `includeSelectors: true` adds `env: staging` to metadata, to the pod template **and**
  to the selectors (the Deployment's `matchLabels` and the Service's `selector`), so everything still
  matches up.
- `k kustomize` renders without applying, and `k apply -k` renders and applies in one go.

**Common mistakes**

- Using `-f overlays/staging` instead of `-k`: kubectl tries to treat `kustomization.yaml` as a
  Kubernetes object, and the apply fails.
- A wrong relative path in `resources` (`../base` instead of `../../base`): `k kustomize` errors
  out that the path is not a valid directory or kustomization.
- Hard-coding `namespace:` in the base files. The overlay still overrides it, but the base is no
  longer environment-neutral.
- Adding a selector-reaching label to a Deployment that already exists: selectors are immutable, so
  the apply is rejected. On a fresh apply, as here, it is fine.

**Check it yourself**

```plain
k kustomize /root/kustomize-lab/overlays/staging | grep -E 'namespace|replicas|env'
k -n exercise-14 get deploy,svc
k -n exercise-14 get pods -l env=staging
```{{exec}}

</details>
