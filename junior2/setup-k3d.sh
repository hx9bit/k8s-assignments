#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

cluster=greeter-lab
registry=greeter-reg
image=localhost:5050/greeter:v1.2.0

for tool in docker k3d kubectl; do
  command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
docker pull hashicorp/http-echo:0.2.3
if k3d cluster list --no-headers | grep -E "^$cluster[[:space:]]"; then
  k3d cluster delete "$cluster"
fi
if k3d registry list --no-headers | grep -E "^$registry[[:space:]]"; then
  k3d registry delete "$registry"
fi

k3d cluster create "$cluster" \
  --registry-create "$registry:127.0.0.1:5050" \
  --port "127.0.0.1:8080:80@loadbalancer" --wait
kubectl config use-context "k3d-$cluster"
docker tag hashicorp/http-echo:0.2.3 "$image"
docker push "$image"

kubectl -n kube-system wait --for=create deployment/traefik --timeout=600s
for component in coredns traefik; do
  kubectl -n kube-system rollout status "deployment/$component" --timeout=600s
done
kubectl apply -f broken-app.yaml
echo "Setup complete. Registry inside the cluster: $registry:5050"
