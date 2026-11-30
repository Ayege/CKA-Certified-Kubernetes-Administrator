#!/bin/bash
# Mock Exam 04 grading rubric. Points per requirement; each question's points sum to its weight.
# Questions adapted from github.com/markdjones82/CKA-PREP-2025-v2 (custom-main).
# Embedded into background.sh by tools/sync.py — edit here, then run sync.
EXAM_NAME="Mock Exam 04"
EXAM_QUESTIONS=17
EXAM_PASS_PCT=66
EXAM_TROUBLESHOOT_Q=17
EXAM_Q1_TITLE="Reuse a retained PV (Storage)";        EXAM_Q1_POINTS=6
EXAM_Q2_TITLE="Helm template Argo CD (Cluster Arch)"; EXAM_Q2_POINTS=5
EXAM_Q3_TITLE="Sidecar container (Workloads)";        EXAM_Q3_POINTS=5
EXAM_Q4_TITLE="Resource allocation (Workloads)";      EXAM_Q4_POINTS=6
EXAM_Q5_TITLE="HorizontalPodAutoscaler (Workloads)";  EXAM_Q5_POINTS=6
EXAM_Q6_TITLE="CRDs and kubectl explain (Arch)";      EXAM_Q6_POINTS=4
EXAM_Q7_TITLE="PriorityClass (Workloads)";            EXAM_Q7_POINTS=5
EXAM_Q8_TITLE="cri-dockerd and sysctls (Arch)";       EXAM_Q8_POINTS=8
EXAM_Q9_TITLE="Taints and tolerations (Scheduling)";  EXAM_Q9_POINTS=5
EXAM_Q10_TITLE="Ingress to Gateway API (Networking)"; EXAM_Q10_POINTS=7
EXAM_Q11_TITLE="NodePort + Ingress (Networking)";     EXAM_Q11_POINTS=6
EXAM_Q12_TITLE="Pick the NetworkPolicy (Networking)"; EXAM_Q12_POINTS=4
EXAM_Q13_TITLE="Default StorageClass (Storage)";      EXAM_Q13_POINTS=5
EXAM_Q14_TITLE="NodePort Service (Networking)";       EXAM_Q14_POINTS=6
EXAM_Q15_TITLE="TLS 1.3 only (Networking)";           EXAM_Q15_POINTS=7
EXAM_Q16_TITLE="kubectl patch limits (Workloads)";    EXAM_Q16_POINTS=5
EXAM_Q17_TITLE="Troubleshooting (API server/etcd)";   EXAM_Q17_POINTS=10

node_ip() { kc get node controlplane -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}'; }
http_code() { curl -s -o /dev/null -m 5 -w '%{http_code}' "$1"; }

q1() {
  local C D
  waitfor "$WAIT" sh -c 'kubectl -n mariadb get pvc mariadb -o jsonpath="{.status.phase}" | grep -qx Bound'
  C=$(kc -n mariadb get pvc mariadb -o json 2>/dev/null)
  D=$(kc -n mariadb get deploy mariadb -o json 2>/dev/null)
  check 1 "PVC mariadb/mariadb: ReadWriteOnce, 250Mi" sh -c '
    echo "$1" | jq -e "(.spec.accessModes|index(\"ReadWriteOnce\")) and .spec.resources.requests.storage==\"250Mi\""' _ "$C"
  check 2 "PVC is Bound to the retained PV mariadb-pv" sh -c '
    echo "$1" | jq -e ".status.phase==\"Bound\" and .spec.volumeName==\"mariadb-pv\""' _ "$C"
  check 1 "~/mariadb-deploy.yaml edited: claimName is mariadb" grep -Eq 'claimName:[[:space:]]*"?mariadb"?[[:space:]]*$' /root/mariadb-deploy.yaml
  check 1 "Deployment mariadb mounts PVC mariadb" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.volumes[]? | select(.persistentVolumeClaim.claimName==\"mariadb\")] | length > 0"' _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n mariadb get deploy mariadb -o jsonpath="{.status.availableReplicas}" | grep -qx 1'
  check 1 "Deployment mariadb is available (1/1)" eq "$(kc -n mariadb get deploy mariadb -o jsonpath='{.status.availableReplicas}')" 1
}

q2() {
  local F=/root/argo-helm.yaml
  check 1 "namespace argocd exists" kc get ns argocd
  check 1 "Helm repo argocd -> https://argoproj.github.io/argo-helm" sh -c '
    helm repo list -o json 2>/dev/null | jq -e "[.[] | select(.name==\"argocd\" and (.url|rtrimstr(\"/\"))==\"https://argoproj.github.io/argo-helm\")] | length > 0"'
  check 1 "/root/argo-helm.yaml rendered from chart argo-cd 7.7.3" grep -q 'helm.sh/chart: argo-cd-7.7.3' "$F"
  check 1 "manifest targets namespace argocd" grep -Eq 'namespace:[[:space:]]*"?argocd"?' "$F"
  check 1 "manifest contains no CustomResourceDefinition" sh -c '[ -s "$1" ] && ! grep -q "kind: CustomResourceDefinition" "$1"' _ "$F"
}

q3() {
  local D; D=$(kc get deploy wordpress -n default -o json 2>/dev/null)
  # the sidecar may be a regular container or a native sidecar (initContainer, restartPolicy Always)
  local S='([.spec.template.spec.containers[]?] + [.spec.template.spec.initContainers[]? | select(.restartPolicy=="Always")]) | map(select(.name=="sidecar")) | first'
  check 1 "container sidecar uses busybox:stable" sh -c "echo \"\$1\" | jq -e '($S).image == \"busybox:stable\"'" _ "$D"
  check 1 "sidecar runs tail -f/-F /var/log/wordpress.log" sh -c "echo \"\$1\" | jq -e '(($S) | ((.command // []) + (.args // [])) | join(\" \")) | test(\"tail -[fF] /var/log/wordpress.log\")'" _ "$D"
  check 1 "wordpress and sidecar share a volume at /var/log" sh -c "echo \"\$1\" | jq -e '
    ([.spec.template.spec.containers[]? | select(.name==\"wordpress\") | .volumeMounts[]? | select(.mountPath==\"/var/log\") | .name]) as \$w |
    ([($S) | .volumeMounts[]? | select(.mountPath==\"/var/log\") | .name]) as \$s |
    (\$w|length) > 0 and (\$s|length) > 0 and (\$w[0] == \$s[0])'" _ "$D"
  check 1 "original wordpress container kept (still busybox writing the log)" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[]? | select(.name==\"wordpress\" and (((.command // []) + (.args // [])) | join(\" \") | test(\"wordpress.log\")))] | length > 0"' _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n default logs deploy/wordpress -c sidecar --tail=5 | grep -q "WordPress is running"'
  check 1 "sidecar logs show the WordPress log lines" sh -c 'kubectl -n default logs deploy/wordpress -c sidecar --tail=5 | grep -q "WordPress is running"'
}

q4() {
  local D FC FM; D=$(kc -n relative-fawn get deploy wordpress -o json 2>/dev/null)
  FC=$(cat /opt/.scenario/q4-free-cpu 2>/dev/null || echo 0); FM=$(cat /opt/.scenario/q4-free-mem 2>/dev/null || echo 0)
  local J='def cpu: if test("m$") then rtrimstr("m")|tonumber else tonumber*1000 end;
    def mem: if test("Ki$") then rtrimstr("Ki")|tonumber/1024 elif test("Mi$") then rtrimstr("Mi")|tonumber
      elif test("Gi$") then rtrimstr("Gi")|tonumber*1024 elif test("M$") then rtrimstr("M")|tonumber*1000000/1048576
      elif test("G$") then rtrimstr("G")|tonumber*1000000000/1048576 else tonumber/1048576 end;'
  check 1 "init container and main container have identical requests and limits" sh -c '
    echo "$1" | jq -e ".spec.template.spec as \$s | (\$s.initContainers|length) > 0 and ([\$s.initContainers[].resources] + [\$s.containers[].resources] | unique | length == 1)"' _ "$D"
  check 1 "cpu and memory requests and limits all set" sh -c '
    echo "$1" | jq -e ".spec.template.spec.containers[0].resources as \$r | \$r.requests.cpu and \$r.requests.memory and \$r.limits.cpu and \$r.limits.memory"' _ "$D"
  check 1 "3 x CPU request uses 50-100% of controlplane's free CPU (${FC}m)" sh -c "
    echo \"\$1\" | jq -e '$J (.spec.template.spec.containers[0].resources.requests.cpu | cpu * 3) as \$t | \$t >= ($FC * 0.5) and \$t <= $FC'" _ "$D"
  check 1 "3 x memory request uses 50-100% of controlplane's free memory (${FM}Mi)" sh -c "
    echo \"\$1\" | jq -e '$J (.spec.template.spec.containers[0].resources.requests.memory | mem * 3) as \$t | \$t >= ($FM * 0.5) and \$t <= $FM'" _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.status.availableReplicas}" | grep -qx 3'
  check 2 "scaled back to 3 replicas, all available on controlplane" sh -c '
    [ "$(echo "$1" | jq -r .spec.replicas)" = 3 ] &&
    kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.status.availableReplicas}" | grep -qx 3 &&
    [ "$(kubectl -n relative-fawn get pods -l app=wordpress --field-selector=status.phase=Running -o jsonpath="{range .items[*]}{.spec.nodeName}{\"\\n\"}{end}" | grep -cx controlplane)" -ge 3 ]' _ "$D"
}

q5() {
  local H; H=$(kc -n autoscale get hpa apache-server -o json 2>/dev/null)
  check 1 "HPA autoscale/apache-server targets Deployment apache-deployment" sh -c '
    echo "$1" | jq -e ".spec.scaleTargetRef.kind==\"Deployment\" and .spec.scaleTargetRef.name==\"apache-deployment\""' _ "$H"
  check 1 "target 50% average CPU utilisation" sh -c '
    echo "$1" | jq -e "[.spec.metrics[]? | select(.resource.name==\"cpu\" and .resource.target.averageUtilization==50)] | length > 0"' _ "$H"
  check 1 "minReplicas 1" sh -c 'echo "$1" | jq -e "(.spec.minReplicas // 1)==1"' _ "$H"
  check 1 "maxReplicas 4" sh -c 'echo "$1" | jq -e ".spec.maxReplicas==4"' _ "$H"
  check 2 "scale-down stabilization window 30s" sh -c 'echo "$1" | jq -e ".spec.behavior.scaleDown.stabilizationWindowSeconds==30"' _ "$H"
}

q6() {
  check 2 "/root/resources.yaml lists every cert-manager CRD" sh -c '
    [ -s /root/resources.yaml ] || exit 1
    names=$(kubectl get crd -o name | sed "s|.*/||" | grep "cert-manager.io\$"); [ -n "$names" ] || exit 1
    for n in $names; do grep -q "$n" /root/resources.yaml || exit 1; done'
  check 2 "/root/subject.yaml documents Certificate spec.subject" sh -c '
    grep -q organizations /root/subject.yaml && grep -q serialNumber /root/subject.yaml && grep -qi subject /root/subject.yaml'
}

q7() {
  local want P; want=$(cat /opt/.scenario/q7-want 2>/dev/null || echo 999)
  P=$(kc get priorityclass high-priority -o json 2>/dev/null)
  check 2 "PriorityClass high-priority value is $want (one below the highest user-defined class)" sh -c 'echo "$1" | jq -e ".value==$2"' _ "$P" "$want"
  check 1 "high-priority is not the global default" sh -c 'echo "$1" | jq -e "(.globalDefault // false)==false"' _ "$P"
  check 1 "busybox-logger uses priorityClassName high-priority" eq \
    "$(kc -n priority get deploy busybox-logger -o jsonpath='{.spec.template.spec.priorityClassName}')" high-priority
  waitfor "$WAIT" sh -c "kubectl -n priority get pods -l app=busybox-logger --field-selector=status.phase=Running -o jsonpath='{.items[*].spec.priority}' | grep -qw $want"
  check 1 "a running busybox-logger pod has priority $want" sh -c \
    "kubectl -n priority get pods -l app=busybox-logger --field-selector=status.phase=Running -o jsonpath='{.items[*].spec.priority}' | grep -qw $want"
}

q8() {
  check 1 "cri-dockerd package installed with dpkg (node01)" on_node01 'dpkg -l cri-dockerd 2>/dev/null | grep -q "^ii"'
  check 1 "cri-docker.service enabled (node01)" on_node01 'systemctl is-enabled cri-docker.service 2>/dev/null | grep -qx enabled'
  check 1 "cri-docker.service active (node01)" on_node01 'systemctl is-active --quiet cri-docker.service'
  check 1 "net.bridge.bridge-nf-call-iptables = 1" on_node01 '[ "$(sysctl -n net.bridge.bridge-nf-call-iptables)" = 1 ]'
  check 1 "net.ipv6.conf.all.forwarding = 1" on_node01 '[ "$(sysctl -n net.ipv6.conf.all.forwarding)" = 1 ]'
  check 1 "net.ipv4.ip_forward = 1" on_node01 '[ "$(sysctl -n net.ipv4.ip_forward)" = 1 ]'
  check 1 "net.netfilter.nf_conntrack_max = 131072" on_node01 '[ "$(sysctl -n net.netfilter.nf_conntrack_max)" = 131072 ]'
  check 1 "all four settings persisted under /etc/sysctl.d or /etc/sysctl.conf" on_node01 '
    for k in net.bridge.bridge-nf-call-iptables net.ipv6.conf.all.forwarding net.ipv4.ip_forward net.netfilter.nf_conntrack_max; do
      cat /etc/sysctl.conf /etc/sysctl.d/*.conf 2>/dev/null | grep -Eq "^[[:space:]]*$k[[:space:]]*=" || exit 1
    done'
}

q9() {
  local P; P=$(kc -n default get pod permission-pod -o json 2>/dev/null)
  check 2 "node01 tainted PERMISSION=granted:NoSchedule" has \
    "$(kc get node node01 -o jsonpath='{range .spec.taints[*]}{.key}={.value}:{.effect} {end}')" "PERMISSION=granted:NoSchedule"
  check 1 "pod permission-pod tolerates PERMISSION=granted:NoSchedule" sh -c '
    echo "$1" | jq -e "[.spec.tolerations[]? | select(.key==\"PERMISSION\" and (.effect==\"NoSchedule\" or .effect==null) and
      ((.operator==\"Exists\") or (.value==\"granted\")))] | length > 0"' _ "$P"
  waitfor "$WAIT" sh -c 'kubectl -n default get pod permission-pod -o jsonpath="{.status.phase}" | grep -qx Running'
  check 2 "permission-pod is Running on node01" sh -c '
    [ "$(kubectl -n default get pod permission-pod -o jsonpath="{.status.phase}/{.spec.nodeName}")" = "Running/node01" ]'
}

q10() {
  local G R; G=$(kc -n default get gateway web-gateway -o json 2>/dev/null); R=$(kc -n default get httproute web-route -o json 2>/dev/null)
  local L='[.spec.listeners[]? | select(.protocol=="HTTPS" and .port==443)]'
  check 1 "Gateway web-gateway uses GatewayClass nginx-class" sh -c 'echo "$1" | jq -e ".spec.gatewayClassName==\"nginx-class\""' _ "$G"
  check 1 "an HTTPS listener on port 443" sh -c "echo \"\$1\" | jq -e '$L | length > 0'" _ "$G"
  check 1 "listener hostname gateway.web.k8s.local" sh -c "echo \"\$1\" | jq -e '$L | map(select(.hostname==\"gateway.web.k8s.local\")) | length > 0'" _ "$G"
  check 1 "listener terminates TLS with Secret web-tls" sh -c "echo \"\$1\" | jq -e '$L | map(select((.tls.mode // \"Terminate\")==\"Terminate\" and ([.tls.certificateRefs[]?.name] | index(\"web-tls\")))) | length > 0'" _ "$G"
  check 1 "HTTPRoute web-route: parent web-gateway, hostname gateway.web.k8s.local" sh -c '
    echo "$1" | jq -e "([.spec.parentRefs[]?.name] | index(\"web-gateway\")) and ([.spec.hostnames[]?] | index(\"gateway.web.k8s.local\"))"' _ "$R"
  check 1 "route matches path prefix /" sh -c '
    echo "$1" | jq -e "[.spec.rules[]? | (.matches // [{}])[] | select(((.path.type // \"PathPrefix\")==\"PathPrefix\") and ((.path.value // \"/\")==\"/\"))] | length > 0"' _ "$R"
  check 1 "route sends traffic to web-service:80" sh -c '
    echo "$1" | jq -e "[.spec.rules[]?.backendRefs[]? | select(.name==\"web-service\" and .port==80)] | length > 0"' _ "$R"
}

q11() {
  local S I NP IP; S=$(kc -n echo-sound get svc echo-service -o json 2>/dev/null); I=$(kc -n echo-sound get ingress echo -o json 2>/dev/null)
  check 1 "Service echo-sound/echo-service is type NodePort" sh -c 'echo "$1" | jq -e ".spec.type==\"NodePort\""' _ "$S"
  check 1 "service port 8080 -> pods' 8080, with endpoints" sh -c '
    echo "$1" | jq -e "[.spec.ports[] | select(.port==8080 and ((.targetPort // 8080)==8080))] | length > 0" &&
    [ -n "$(kubectl -n echo-sound get endpoints echo-service -o jsonpath="{.subsets[*].addresses[*].ip}")" ]' _ "$S"
  check 1 "Ingress echo-sound/echo for host example.org" sh -c 'echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"example.org\")] | length > 0"' _ "$I"
  check 1 "path /echo -> echo-service:8080" sh -c '
    echo "$1" | jq -e "[.spec.rules[]? | select(.host==\"example.org\") | .http.paths[]? |
      select(.path==\"/echo\" and .backend.service.name==\"echo-service\" and .backend.service.port.number==8080)] | length > 0"' _ "$I"
  NP=$(echo "$S" | jq -r '.spec.ports[0].nodePort // empty' 2>/dev/null); IP=$(node_ip)
  check 2 "curl NODEIP:NODEPORT/echo returns 200" eq "$(http_code "http://$IP:${NP:-0}/echo")" 200
}

q12() {
  local Z; Z=$(kc -n backend get netpol policy-z -o json 2>/dev/null)
  check 3 "policy-z (frontend namespace + app=frontend, TCP 80) deployed in backend" sh -c '
    echo "$1" | jq -e ".spec.podSelector.matchLabels.app==\"backend\" and (.spec.ingress[0].from|length)==2 and .spec.ingress[0].ports[0].port==80"' _ "$Z"
  check 1 "the wider policies (policy-x, policy-y) are not deployed" sh -c '
    ! kubectl -n backend get netpol policy-x >/dev/null 2>&1 && ! kubectl -n backend get netpol policy-y >/dev/null 2>&1'
}

q13() {
  local SC; SC=$(kc get sc local-storage -o json 2>/dev/null)
  check 1 "StorageClass local-storage uses rancher.io/local-path" sh -c 'echo "$1" | jq -e ".provisioner==\"rancher.io/local-path\""' _ "$SC"
  check 1 "volumeBindingMode WaitForFirstConsumer" sh -c 'echo "$1" | jq -e ".volumeBindingMode==\"WaitForFirstConsumer\""' _ "$SC"
  check 1 "local-storage is the default class" sh -c 'echo "$1" | jq -e ".metadata.annotations[\"storageclass.kubernetes.io/is-default-class\"]==\"true\""' _ "$SC"
  check 1 "it is the only default class" sh -c '
    [ "$(kubectl get sc -o json | jq "[.items[] | select(.metadata.annotations[\"storageclass.kubernetes.io/is-default-class\"]==\"true\")] | length")" = 1 ]'
  check 1 "StorageClass standard still exists (not deleted)" kc get sc standard
}

q14() {
  local D S IP; D=$(kc -n relative get deploy nodeport-deployment -o json 2>/dev/null); S=$(kc -n relative get svc nodeport-service -o json 2>/dev/null)
  check 1 "deployment declares containerPort 80, name http, TCP" sh -c '
    echo "$1" | jq -e "[.spec.template.spec.containers[0].ports[]? | select(.containerPort==80 and .name==\"http\" and ((.protocol // \"TCP\")==\"TCP\"))] | length > 0"' _ "$D"
  check 1 "Service relative/nodeport-service is type NodePort" sh -c 'echo "$1" | jq -e ".spec.type==\"NodePort\""' _ "$S"
  check 1 "service port 80 -> container port 80 (or http), TCP" sh -c '
    echo "$1" | jq -e "[.spec.ports[] | select(.port==80 and ((.targetPort // 80)==80 or .targetPort==\"http\") and ((.protocol // \"TCP\")==\"TCP\"))] | length > 0"' _ "$S"
  check 1 "nodePort 30080" sh -c 'echo "$1" | jq -e "[.spec.ports[] | select(.nodePort==30080)] | length > 0"' _ "$S"
  check 1 "service selects both deployment pods" sh -c '
    [ "$(kubectl -n relative get endpoints nodeport-service -o jsonpath="{.subsets[*].addresses[*].ip}" | wc -w)" -ge 2 ]'
  IP=$(node_ip)
  check 1 "curl NODEIP:30080 returns 200" eq "$(http_code "http://$IP:30080/")" 200
}

q15() {
  local CM IP; CM=$(kc -n nginx-static get cm nginx-config -o jsonpath='{.data.nginx\.conf}' 2>/dev/null)
  IP=$(kc -n nginx-static get svc nginx-static -o jsonpath='{.spec.clusterIP}' 2>/dev/null)
  check 2 "ConfigMap nginx-config allows TLSv1.3 only" sh -c '
    echo "$1" | grep -Eq "^[[:space:]]*ssl_protocols[[:space:]]+TLSv1\.3[[:space:]]*;" && ! echo "$1" | grep -q "TLSv1\.2"' _ "$CM"
  check 1 "/etc/hosts maps the service IP to ckaquestion.k8s.local" sh -c '
    [ -n "$1" ] && grep -Eq "^[[:space:]]*$1[[:space:]]+(.*[[:space:]])?ckaquestion\.k8s\.local([[:space:]]|\$)" /etc/hosts' _ "$IP"
  waitfor "$WAIT" curl -sk --tlsv1.3 -m 5 --resolve "ckaquestion.k8s.local:443:$IP" https://ckaquestion.k8s.local
  check 2 "live: TLS 1.2 handshake refused while TLS 1.3 works (pod picked up the new config)" sh -c '
    curl -sk --tlsv1.3 -m 5 --resolve "ckaquestion.k8s.local:443:$1" https://ckaquestion.k8s.local >/dev/null &&
    ! curl -sk --tls-max 1.2 -m 5 --resolve "ckaquestion.k8s.local:443:$1" https://ckaquestion.k8s.local >/dev/null' _ "$IP"
  check 2 "curl -k --tlsv1.3 https://ckaquestion.k8s.local works by name" curl -sk --tlsv1.3 -m 5 https://ckaquestion.k8s.local
}

q16() {
  local D; D=$(kc -n patch-ns get deploy resource-app -o json 2>/dev/null)
  local R='.spec.template.spec.containers[] | select(.name=="nginx") | .resources'
  check 1 "nginx CPU limit 500m" sh -c "echo \"\$1\" | jq -e '($R).limits.cpu==\"500m\"'" _ "$D"
  check 1 "nginx memory limit 512Mi" sh -c "echo \"\$1\" | jq -e '($R).limits.memory==\"512Mi\"'" _ "$D"
  check 1 "requests unchanged (100m / 128Mi)" sh -c "echo \"\$1\" | jq -e '($R).requests.cpu==\"100m\" and ($R).requests.memory==\"128Mi\"'" _ "$D"
  waitfor "$WAIT" sh -c 'kubectl -n patch-ns get deploy resource-app -o json | jq -e ".status.updatedReplicas==2 and .status.availableReplicas==2 and .status.replicas==2"'
  check 1 "2 replicas available, all on the new spec" sh -c '
    kubectl -n patch-ns get deploy resource-app -o json | jq -e ".spec.replicas==2 and .status.updatedReplicas==2 and .status.availableReplicas==2 and .status.replicas==2"'
  check 1 "limits were changed with kubectl patch (field manager kubectl-patch)" sh -c '
    echo "$1" | jq -e "[.metadata.managedFields[]? | select(.manager==\"kubectl-patch\") | .fieldsV1 | tostring | select(test(\"f:limits\"))] | length > 0"' _ "$D"
}

q17() {
  if [ ! -f /opt/.broke ]; then note "not attempted: /opt/break.sh was never run"; MAX=10; return; fi
  waitfor "$WAIT" kubectl get --raw=/readyz
  api_check
  local want; want=$(grep -oP '(?<=--etcd-servers=)\S+' /opt/.scenario/kube-apiserver.yaml.orig 2>/dev/null)
  check 2 "kube-apiserver points at the etcd client port again" sh -c \
    'grep -q -- "--etcd-servers=$1\$" /etc/kubernetes/manifests/kube-apiserver.yaml || grep -q -- "--etcd-servers=$1 " /etc/kubernetes/manifests/kube-apiserver.yaml' _ "$want"
  check 3 "API server answers /readyz" kc get --raw=/readyz
  check 1 "kubectl get nodes works" kc get nodes
  check 1 "kubectl get pods -A works" kc get pods -A
  check 2 "every node Ready" sh -c 'out=$(kubectl get nodes --no-headers) && [ -n "$out" ] && ! echo "$out" | grep -qv " Ready"'
  check 1 "control-plane static pods all Running" sh -c '
    p=$(kubectl -n kube-system get pods -l tier=control-plane --no-headers) && [ -n "$p" ] &&
    ! echo "$p" | awk "{print \$3}" | grep -qv Running'
}
