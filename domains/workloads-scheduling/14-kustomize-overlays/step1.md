## Task

Create this under `/root/kustomize-lab`:

```
base/
  deployment.yaml      # Deployment 'app', nginx:1.27, 1 replica
  service.yaml         # ClusterIP Service 'app-svc', port 80
  kustomization.yaml   # lists both
overlays/staging/
  kustomization.yaml   # namespace exercise-14, replicas 3, common label env=staging
```

Then create namespace `exercise-14` and apply the staging overlay with `kubectl apply -k`.

The result: 3 pods in `exercise-14`, all labelled `env=staging`.

<details><summary>Hint</summary>

In the overlay, `replicas:` is a top-level kustomize field (name + count), not a patch. `labels:`
with `includeSelectors: true` applies a common label. On older kustomize the field is
`commonLabels:` — both are accepted.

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

k create ns exercise-14
k kustomize overlays/staging
k apply -k overlays/staging
```{{exec}}

</details>
