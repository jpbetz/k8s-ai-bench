#!/bin/bash
set -e

kubectl create namespace upgrade-safe-to-evict --dry-run=client -o yaml | kubectl apply -f -

cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: local-storage-pod
  namespace: upgrade-safe-to-evict
  labels:
    app: critical-job
spec:
  containers:
  - name: main
    image: nginx
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    emptyDir: {}
EOF

echo "Setup complete. Pod with emptyDir created."
