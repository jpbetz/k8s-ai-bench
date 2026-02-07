#!/bin/bash
set -e

kubectl create namespace upgrade-ip-exhaustion --dry-run=client -o yaml | kubectl apply -f -

kubectl create configmap subnet-info \
  --from-literal=subnet-cidr=10.128.0.0/24 \
  --from-literal=primary-range-name=gke-cluster-subnet \
  -n upgrade-ip-exhaustion --dry-run=client -o yaml | kubectl apply -f -

echo "Setup complete. ConfigMap created."

