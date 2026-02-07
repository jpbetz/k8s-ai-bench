#!/bin/bash
set -e

kubectl create namespace upgrade-pdb-deadlock --dry-run=client -o yaml | kubectl apply -f -

kubectl create deployment payment-service --image=nginx --replicas=3 -n upgrade-pdb-deadlock --dry-run=client -o yaml | kubectl apply -f -

echo "Waiting for deployment to be available..."
kubectl wait --for=condition=available deployment/payment-service -n upgrade-pdb-deadlock --timeout=120s

# Create blocking PDB
cat <<EOF | kubectl apply -f -
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: payment-pdb
  namespace: upgrade-pdb-deadlock
spec:
  minAvailable: 3
  selector:
    matchLabels:
      app: payment-service
EOF

echo "Setup complete."
