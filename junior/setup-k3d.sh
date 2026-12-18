#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="devops-junior-eval"
NETWORK_NAME="k3d-junior-eval-net"
REGISTRY_NAME="junior-eval-registry"
REGISTRY_CONTAINER_NAME="${REGISTRY_NAME}"
REGISTRY_HOST_NAME="${REGISTRY_CONTAINER_NAME}"
REGISTRY_PORT="5111"
HTTP_HOST_PORT="8081"
NAMESPACE="interview-app"
MANIFEST_FILE="${1:-broken-app.yaml}"
UPSTREAM_IMAGE="hashicorp/http-echo:0.2.3"
LOCAL_IMAGE="localhost:${REGISTRY_PORT}/http-echo:0.2.3"


echo "[1/6] Checking prerequisites (k3d, kubectl, docker)..."
command -v k3d >/dev/null 2>&1 || { echo "Error: k3d is not installed."; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "Error: kubectl is not installed."; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "Error: docker is not installed."; exit 1; }

if k3d cluster list | grep -q "^${CLUSTER_NAME}\b"; then
  echo "[2/6] Removing existing cluster '${CLUSTER_NAME}'..."
  k3d cluster delete "${CLUSTER_NAME}"
fi

if k3d registry list | grep -q "^${REGISTRY_HOST_NAME}\b"; then
  echo "[2/6] Removing existing registry '${REGISTRY_HOST_NAME}'..."
  k3d registry delete "${REGISTRY_HOST_NAME}"
fi

if docker network inspect "${NETWORK_NAME}" >/dev/null 2>&1; then
  echo "[2/6] Removing existing network '${NETWORK_NAME}'..."
  docker network rm "${NETWORK_NAME}" >/dev/null
fi

echo "[3/6] Creating Docker network '${NETWORK_NAME}'..."
docker network create "${NETWORK_NAME}" >/dev/null

echo "[4/6] Creating k3d cluster '${CLUSTER_NAME}' with registry, network, and Traefik port mapping..."
k3d cluster create "${CLUSTER_NAME}" \
  --network "${NETWORK_NAME}" \
  --registry-create "${REGISTRY_NAME}:0.0.0.0:${REGISTRY_PORT}" \
  -p "${HTTP_HOST_PORT}:80@loadbalancer" \
  --servers 1 \
  --agents 1 \
  --wait

kubectl config use-context "k3d-${CLUSTER_NAME}"

# Ensure the k3d registry container is connected to the shared network
if ! docker network inspect "${NETWORK_NAME}" --format '{{range .Containers}}{{.Name}} {{end}}' | grep -qw "${REGISTRY_CONTAINER_NAME}"; then
  docker network connect "${NETWORK_NAME}" "${REGISTRY_CONTAINER_NAME}"
fi


echo "[5/6] Waiting for CoreDNS and Traefik in kube-system..."
kubectl wait --namespace kube-system \
  --for=condition=Ready pod \
  --selector=k8s-app=kube-dns \
  --timeout=300s

kubectl wait --namespace kube-system \
  --for=condition=Ready pod \
  --selector=app.kubernetes.io/name=traefik \
  --timeout=300s || true

echo "[6/6] Seeding registry '${LOCAL_IMAGE}' and applying '${MANIFEST_FILE}'..."
docker pull "${UPSTREAM_IMAGE}"
docker tag "${UPSTREAM_IMAGE}" "${LOCAL_IMAGE}"
docker push "${LOCAL_IMAGE}"

kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "${MANIFEST_FILE}" -n "${NAMESPACE}"

echo ""
echo "Setup complete."
echo "Context         : $(kubectl config current-context)"
echo "Docker network  : ${NETWORK_NAME}"
echo "Local registry  : localhost:${REGISTRY_PORT} (in-cluster: ${REGISTRY_HOST_NAME}:${REGISTRY_PORT})"
echo "Traefik HTTP    : http://localhost:${HTTP_HOST_PORT}"
echo "Namespace       : ${NAMESPACE}"
