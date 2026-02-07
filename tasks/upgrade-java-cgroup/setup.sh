#!/bin/bash
set -e

kubectl create namespace upgrade-java-cgroup --dry-run=client -o yaml | kubectl apply -f -

# Create a pod with an old Java version (simulated by name/label, as we might not want to pull a huge image)
# We use a standard nginx image but label/name it to imply the scenario.
kubectl run legacy-java-app \
  --image=nginx \
  --restart=Never \
  -n upgrade-java-cgroup \
  --labels="language=java,version=8u212" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Setup complete. Legacy Java app created."
