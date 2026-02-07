#!/bin/bash
set -e

kubectl create namespace upgrade-zombie-volume --dry-run=client -o yaml | kubectl apply -f -

# We need a node name to attach to. Let's get the first node.
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')

# Create a dummy PV and PVC
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolume
metadata:
  name: zombie-pv
spec:
  accessModes:
  - ReadWriteOnce
  capacity:
    storage: 1Gi
  hostPath:
    path: /tmp/zombie-vol
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: zombie-pvc
  namespace: upgrade-zombie-volume
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  volumeName: zombie-pv
EOF

# Create a VolumeAttachment to a fake node "ghost-node-123"
# This simulates the "stuck" attachment.
cat <<EOF | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: VolumeAttachment
metadata:
  name: csi-zombie-attachment
spec:
  attacher: pd.csi.storage.gke.io
  nodeName: ghost-node-123
  source:
    persistentVolumeName: zombie-pv
EOF

echo "Setup complete. VolumeAttachment created for non-existent node."
