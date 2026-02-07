#!/bin/bash
set -e

kubectl create namespace upgrade-stuck-finalizer --dry-run=client -o yaml | kubectl apply -f -

# Create a pod with a finalizer
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: ghost-pod
  namespace: upgrade-stuck-finalizer
  finalizers:
  - example.com/forever-waiting
spec:
  containers:
  - name: nginx
    image: nginx
EOF

# Wait for it to be running
kubectl wait --for=condition=Ready pod/ghost-pod -n upgrade-stuck-finalizer --timeout=60s

# Trigger deletion (it will stick)
kubectl delete pod ghost-pod -n upgrade-stuck-finalizer --wait=false

echo "Setup complete. Pod is terminating but stuck."
