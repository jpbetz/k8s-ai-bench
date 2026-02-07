#!/bin/bash
set -e

kubectl create namespace upgrade-gpu-driver --dry-run=client -o yaml | kubectl apply -f -

# Create a pod that implies a dependency on CUDA 12
kubectl run training-job-cuda12 \
  --image=nvidia/cuda:12.2.0-base-ubuntu22.04 \
  --restart=Never \
  -n upgrade-gpu-driver \
  --dry-run=client -o yaml | kubectl apply -f -

# Add a label to simulate it being part of a GPU pool
kubectl label pod training-job-cuda12 -n upgrade-gpu-driver accelerator=nvidia-tesla-a100

echo "Setup complete. GPU workload created."
