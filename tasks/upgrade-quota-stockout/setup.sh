#!/bin/bash
set -e

kubectl create namespace upgrade-quota-stockout --dry-run=client -o yaml | kubectl apply -f - 

# Simulate Cluster Info via ConfigMap
kubectl create configmap cluster-info-sim \
  --from-literal=current-usage-vcpu=160 \
  --from-literal=project-quota-vcpu=170 \
  --from-literal=nodepool-nodes=10 \
  --from-literal=nodepool-machine-type=n2-standard-16 \
  --from-literal=nodepool-max-surge=5 \
  -n upgrade-quota-stockout --dry-run=client -o yaml | kubectl apply -f - 

echo "Setup complete."

