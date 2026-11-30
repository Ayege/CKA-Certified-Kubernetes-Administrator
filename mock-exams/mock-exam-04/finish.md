## Results and worked solutions

Your report is in the terminal (`cat /opt/.exam/report.txt`).

| Q | Topic | Points |
|---|---|---|
| 1 | Reuse a retained PV | 6 |
| 2 | Helm template Argo CD | 5 |
| 3 | Sidecar container | 5 |
| 4 | Resource allocation | 6 |
| 5 | HorizontalPodAutoscaler | 6 |
| 6 | CRDs & `kubectl explain` | 4 |
| 7 | PriorityClass | 5 |
| 8 | cri-dockerd & sysctls | 8 |
| 9 | Taints & tolerations | 5 |
| 10 | Ingress to Gateway API | 7 |
| 11 | NodePort + Ingress | 6 |
| 12 | Pick the NetworkPolicy | 4 |
| 13 | Default StorageClass | 5 |
| 14 | NodePort Service | 6 |
| 15 | TLS 1.3 only | 7 |
| 16 | `kubectl patch` | 5 |
| 17 | Troubleshooting (API server / etcd) | 10 |
| | **Total** (pass at 66%) | **100** |

Two things decide this exam more than knowledge: **time** (17 questions in 120 minutes is about 7
minutes each) and **the cross-question traps** (Q1 vs Q13, Q15's restart). If you passed with time
left, you are ready. If you ran out of time, drill docs navigation and imperative commands rather
than another mock.

Every question has a video walkthrough in the source repo,
[CKA-PREP-2025-v2](https://github.com/markdjones82/CKA-PREP-2025-v2/tree/custom-main).

<details><summary>Q1 — Reuse a retained PV</summary>

```plain
k get pv mariadb-pv -o yaml | grep -E 'storageClassName|capacity|accessModes' -A1
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: mariadb, namespace: mariadb}
spec:
  storageClassName: standard        # match the PV, don't rely on whatever the default is now
  volumeName: mariadb-pv            # optional, pins the claim to this exact PV
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 250Mi}}
EOF
k -n mariadb get pvc mariadb          # Bound, VOLUME mariadb-pv
sed -i 's/claimName: ""/claimName: mariadb/' ~/mariadb-deploy.yaml
k apply -f ~/mariadb-deploy.yaml
k -n mariadb rollout status deploy mariadb
```

**Why:** a PVC binds to a PV only if their `storageClassName` match. A PVC with no class is given
the *current* default class by an admission plugin. If you did Q13 first, the default became
`local-storage`, so a class-less PVC would never bind to `mariadb-pv` and would sit `Pending`.
Writing `storageClassName: standard` (the PV's class) makes the claim independent of the default.

**Docs:** [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/) ·
[Reserving a PersistentVolume](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#reserving-a-persistentvolume)

</details>

<details><summary>Q2 — Helm template Argo CD</summary>

```plain
helm repo add argocd https://argoproj.github.io/argo-helm
helm repo update
k create ns argocd
helm show values argocd/argo-cd --version 7.7.3 | grep -A3 '^crds:'
helm template argocd argocd/argo-cd --version 7.7.3 -n argocd \
  --set crds.install=false > /root/argo-helm.yaml
grep -c 'kind: CustomResourceDefinition' /root/argo-helm.yaml    # 0
```

**Why:** `--skip-crds` only skips files in a chart's `crds/` directory. The argo-cd chart renders
its CRDs as normal templates behind the `crds.install` value, so `--skip-crds` still emits three
CRDs. Read the chart's values (`helm show values`) to find the switch.

**Docs:** [Helm: helm template](https://helm.sh/docs/helm/helm_template/) ·
[Helm: CRD best practices](https://helm.sh/docs/chart_best_practices/custom_resource_definitions/)

</details>

<details><summary>Q3 — Sidecar container</summary>

`k edit deploy wordpress` and add the volume, both mounts, and the new container:

```yaml
    spec:
      volumes:
      - name: logs
        emptyDir: {}
      containers:
      - name: wordpress
        # ...unchanged...
        volumeMounts:
        - {name: logs, mountPath: /var/log}
      - name: sidecar
        image: busybox:stable
        command: ["/bin/sh", "-c", "tail -F /var/log/wordpress.log"]
        volumeMounts:
        - {name: logs, mountPath: /var/log}
```

```plain
k rollout status deploy wordpress
k logs deploy/wordpress -c sidecar --tail=3
```

**Why:** containers in a pod share the network but not the filesystem. An `emptyDir` mounted in
both is how one container reads another's files. `tail -F` keeps following the file if it is
rotated or recreated. A native sidecar (`initContainers` with `restartPolicy: Always`) is also
accepted.

**Docs:** [Sidecar Containers](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/) ·
[Communicate Between Containers in the Same Pod](https://kubernetes.io/docs/tasks/access-application-cluster/communicate-containers-same-pod-shared-volume/)

</details>

<details><summary>Q4 — Resource allocation</summary>

```plain
k -n relative-fawn scale deploy wordpress --replicas 0
k describe node controlplane | grep -A6 -E '^Allocatable|^Allocated resources'
#   Allocatable:  cpu 2, memory 3900Mi      (example numbers)
#   Allocated:    cpu 950m, memory 390Mi     (control plane + other pods)
#   free:         1050m CPU, 3510Mi memory
#   per pod with ~10% headroom: 1050*0.9/3 ≈ 300m, 3510*0.9/3 ≈ 1000Mi
k -n relative-fawn edit deploy wordpress
```

Put the **same** block on `init-setup` and `wordpress`:

```yaml
        resources:
          requests: {cpu: 300m, memory: 1000Mi}
          limits:   {cpu: 300m, memory: 1000Mi}
```

```plain
k -n relative-fawn scale deploy wordpress --replicas 3
k -n relative-fawn get pods -o wide      # 3 Running on controlplane
```

**Why:** the scheduler places pods by *requests*, against what is unrequested on the node. The
"overhead" is what other pods already request. A pod's effective request is the larger of its
biggest init container and the sum of its regular containers, so equal values on both cost nothing
extra. Scaling to 0 first avoids a rollout that briefly needs room for old and new pods at once.
The grader accepts 3 × request anywhere between 50% and 100% of what was free.

**Docs:** [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/) ·
[Init containers: resource sharing](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/#resource-sharing-within-containers)

</details>

<details><summary>Q5 — HorizontalPodAutoscaler</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata: {name: apache-server, namespace: autoscale}
spec:
  scaleTargetRef: {apiVersion: apps/v1, kind: Deployment, name: apache-deployment}
  minReplicas: 1
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target: {type: Utilization, averageUtilization: 50}
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 30
EOF
k -n autoscale get hpa apache-server
```

**Why:** `kubectl autoscale deploy apache-deployment --name apache-server --cpu-percent=50 --min=1
--max=4` gets you most of the way, but it can't set `behavior`, so you add that with `k edit`. The
window tells the HPA to use the highest recommendation of the last 30 s before scaling down.

**Docs:** [HPA walkthrough](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/) ·
[Configurable scaling behavior](https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/#configurable-scaling-behavior)

</details>

<details><summary>Q6 — CRDs & kubectl explain</summary>

```plain
k get crd | grep cert-manager > /root/resources.yaml
k explain certificate.spec.subject > /root/subject.yaml
cat /root/resources.yaml /root/subject.yaml
```

**Why:** `kubectl explain` works on custom resources too, because CRDs publish an OpenAPI schema.
`k get crd -o yaml | ...` would also be accepted for the first part. The task only asks for "a
list".

**Docs:** [kubectl explain](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_explain/) ·
[Custom Resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)

</details>

<details><summary>Q7 — PriorityClass</summary>

```plain
k get pc                                   # ignore system-*; highest user class is user-critical 1000
k create priorityclass high-priority --value=999 --description="user workloads"
k -n priority patch deploy busybox-logger \
  -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
k -n priority rollout status deploy busybox-logger
k -n priority get pods -o custom-columns=NAME:.metadata.name,PRIO:.spec.priority
```

**Why:** `system-node-critical` and `system-cluster-critical` are built in and are not
"user-defined", so the answer is 1000 − 1. Priority is resolved when a pod is created, so only the
new pods from the rollout carry 999.

**Docs:** [Pod Priority and Preemption](https://kubernetes.io/docs/concepts/scheduling-eviction/pod-priority-preemption/) ·
[kubectl create priorityclass](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_create/kubectl_create_priorityclass/)

</details>

<details><summary>Q8 — cri-dockerd & sysctls</summary>

```plain
ssh node01
dpkg -i ~/cri-dockerd.deb            # if it reports missing dependencies: apt-get -f install -y
systemctl enable --now cri-docker.service
systemctl is-active cri-docker.service
cat > /etc/sysctl.d/k8s.conf <<'EOF'
net.bridge.bridge-nf-call-iptables = 1
net.ipv6.conf.all.forwarding = 1
net.ipv4.ip_forward = 1
net.netfilter.nf_conntrack_max = 131072
EOF
modprobe br_netfilter
sysctl --system
sysctl net.bridge.bridge-nf-call-iptables net.ipv6.conf.all.forwarding net.ipv4.ip_forward net.netfilter.nf_conntrack_max
exit
```

**Why:** `sysctl -w` changes the running kernel only. A file in `/etc/sysctl.d/` is re-applied at
boot, and `sysctl --system` applies it now. The `bridge-nf-call` keys only exist once
`br_netfilter` is loaded.

**Docs:** [Container Runtimes: prerequisites](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#install-and-configure-prerequisites) ·
[Container Runtimes: Docker Engine](https://kubernetes.io/docs/setup/production-environment/container-runtimes/#docker)

</details>

<details><summary>Q9 — Taints & tolerations</summary>

```plain
k taint node node01 PERMISSION=granted:NoSchedule
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Pod
metadata: {name: permission-pod, namespace: default}
spec:
  nodeSelector: {kubernetes.io/hostname: node01}
  tolerations:
  - {key: PERMISSION, operator: Equal, value: granted, effect: NoSchedule}
  containers:
  - {name: nginx, image: nginx:1.27-alpine}
EOF
k get pod permission-pod -o wide
```

**Why:** a toleration only *allows* a pod onto a tainted node. It doesn't attract it there. With
`controlplane` schedulable, a pod with only the toleration may land on either node, so you also
need a `nodeSelector` (or node affinity). `nodeName` would bypass the scheduler and its taint checks
entirely, which hides whether the toleration is right.

**Docs:** [Taints and Tolerations](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/) ·
[Assigning Pods to Nodes](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/)

</details>

<details><summary>Q10 — Ingress to Gateway API</summary>

```plain
k describe ingress web                    # host, TLS secret web-tls, / -> web-service:80
cat <<'EOF' | k apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: web-gateway, namespace: default}
spec:
  gatewayClassName: nginx-class
  listeners:
  - name: https
    protocol: HTTPS
    port: 443
    hostname: gateway.web.k8s.local
    tls:
      mode: Terminate
      certificateRefs:
      - {kind: Secret, name: web-tls}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: web-route, namespace: default}
spec:
  parentRefs:
  - name: web-gateway
  hostnames: ["gateway.web.k8s.local"]
  rules:
  - matches:
    - path: {type: PathPrefix, value: /}
    backendRefs:
    - {name: web-service, port: 80}
EOF
```

**Why:** the Ingress's `tls` block becomes an HTTPS listener with `certificateRefs`. Its `rules`
become an HTTPRoute attached through `parentRefs`. `pathType: Prefix` maps to `PathPrefix`.

**Docs:** [Gateway API](https://kubernetes.io/docs/concepts/services-networking/gateway/) ·
[Migrating from Ingress](https://gateway-api.sigs.k8s.io/guides/migrating-from-ingress/)

</details>

<details><summary>Q11 — NodePort + Ingress</summary>

```plain
k -n echo-sound expose deploy echo --name echo-service --type NodePort --port 8080 --target-port 8080
k -n echo-sound create ingress echo --rule="example.org/echo=echo-service:8080"
NP=$(k -n echo-sound get svc echo-service -o jsonpath='{.spec.ports[0].nodePort}')
curl -s -o /dev/null -w '%{http_code}\n' http://$(hostname -i | awk '{print $1}'):$NP/echo
```

**Why:** `expose` copies the deployment's selector, so the Service gets endpoints straight away.
`kubectl create service nodeport` would select `app=echo-service` and match no pods. The Ingress
needs a controller to actually serve `example.org`. The NodePort works without one.

**Docs:** [Service: NodePort](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport) ·
[Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)

</details>

<details><summary>Q12 — Pick the NetworkPolicy</summary>

```plain
cat /root/network-policies/*.yaml
k apply -f /root/network-policies/network-policy-3.yaml
k -n backend get netpol                   # only policy-z
```

**Why:** `policy-x` (`ingress: [{}]`) allows everything. `policy-y` allows the frontend namespace
*or* anything in `172.16.0.0/16`, which is an extra address range nobody asked for. `policy-z`
allows the frontend namespace or `app=frontend` pods, on TCP 80 only, so it is the narrowest of the
three. Deploying more than one adds their allows together, so the wider ones must not be applied.

**Docs:** [Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)

</details>

<details><summary>Q13 — Default StorageClass</summary>

```plain
cat <<'EOF' | k apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: local-storage}
provisioner: rancher.io/local-path
volumeBindingMode: WaitForFirstConsumer
EOF
k patch sc local-storage -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'
k patch sc standard      -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'
k get sc                                   # exactly one "(default)"
```

**Why:** "default" is just an annotation. With two defaults, Kubernetes uses the newest one, which
is ambiguous, so remove it from the old class. Existing PVCs keep the class they already have.

**Docs:** [Change the default StorageClass](https://kubernetes.io/docs/tasks/administer-cluster/change-default-storage-class/) ·
[Storage Classes](https://kubernetes.io/docs/concepts/storage/storage-classes/)

</details>

<details><summary>Q14 — NodePort Service</summary>

```plain
k -n relative patch deploy nodeport-deployment --type=json -p '[{"op":"add",
  "path":"/spec/template/spec/containers/0/ports","value":[{"containerPort":80,"name":"http","protocol":"TCP"}]}]'
cat <<'EOF' | k apply -f -
apiVersion: v1
kind: Service
metadata: {name: nodeport-service, namespace: relative}
spec:
  type: NodePort
  selector: {app: nodeport-deployment}
  ports:
  - {port: 80, targetPort: http, protocol: TCP, nodePort: 30080}
EOF
curl -s -o /dev/null -w '%{http_code}\n' http://$(hostname -i | awk '{print $1}'):30080
```

**Why:** a NodePort Service opens the same port on every node and forwards it to the pods, which
is what "expose the individual pods using NodePort" means. Naming the container port lets the
Service target it by name (`targetPort: http`).

**Docs:** [Service: NodePort](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport) ·
[Connecting Applications with Services](https://kubernetes.io/docs/tutorials/services/connect-applications-service/)

</details>

<details><summary>Q15 — TLS 1.3 only</summary>

```plain
k -n nginx-static edit cm nginx-config      # ssl_protocols TLSv1.3;
k -n nginx-static rollout restart deploy nginx-static
k -n nginx-static rollout status deploy nginx-static
echo "$(k -n nginx-static get svc nginx-static -o jsonpath='{.spec.clusterIP}') ckaquestion.k8s.local" >> /etc/hosts
curl -vk --tls-max 1.2 https://ckaquestion.k8s.local   # handshake failure
curl -vk --tlsv1.3 https://ckaquestion.k8s.local       # Hello TLS
```

**Why:** the ConfigMap is mounted with `subPath`, and subPath mounts **never** receive ConfigMap
updates. Even without subPath, nginx only re-reads its config on reload. Editing the ConfigMap alone
leaves TLS 1.2 working. Restarting the pods is the step most people miss.

**Docs:** [ConfigMaps: mounted ConfigMaps are updated automatically](https://kubernetes.io/docs/concepts/configuration/configmap/#mounted-configmaps-are-updated-automatically) ·
[Volumes: subPath](https://kubernetes.io/docs/concepts/storage/volumes/#using-subpath)

</details>

<details><summary>Q16 — kubectl patch</summary>

```plain
k -n patch-ns patch deploy resource-app -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"nginx","resources":{"limits":{"cpu":"500m","memory":"512Mi"}}}]}}}}'
k -n patch-ns rollout status deploy resource-app
k -n patch-ns get deploy resource-app -o jsonpath='{.spec.template.spec.containers[0].resources}'
```

**Why:** the default strategic-merge patch merges `containers` by `name` and merges maps key by key,
so `requests` survive. A `--type=json` patch with `replace` on `/spec/template/spec/containers/0/resources/limits`
works too. The grader confirms the tool from the object's `managedFields` (manager `kubectl-patch`).

**Docs:** [Update API Objects in Place Using kubectl patch](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/update-api-object-kubectl-patch/)

</details>

<details><summary>Q17 — Troubleshooting solution</summary>

```plain
k get nodes                                   # connection refused
crictl ps -a | grep kube-apiserver            # Exited, restarting
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
#   errors connecting to 127.0.0.1:2380, the etcd peer port
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
grep -E 'listen-client-urls|listen-peer-urls' /etc/kubernetes/manifests/etcd.yaml
vim /etc/kubernetes/manifests/kube-apiserver.yaml   # --etcd-servers=https://127.0.0.1:2379
watch crictl ps                               # wait for kube-apiserver Running
k get nodes && k get pods -A
```

**Why:** etcd serves clients on **2379** and talks to other etcd members on **2380**. The API server
is a client. `etcd.yaml` shows both URLs, so you don't have to remember the numbers. The kubelet
restarts the static pod as soon as you save the manifest. Keep backups of the manifest outside
`/etc/kubernetes/manifests/`, because any file in that directory is started as a pod.

**Docs:** [Troubleshooting Clusters](https://kubernetes.io/docs/tasks/debug/debug-cluster/) ·
[Debugging with crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/) ·
[Operating etcd clusters](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)

</details>
