#!/bin/bash
set -e

# Try to create a pod in the namespace. It should succeed if the webhook is fixed (deleted or reconfigured).
kubectl run test-pod-verify --image=nginx -n upgrade-broken-webhook --restart=Never

# Clean up the test pod
kubectl delete pod test-pod-verify -n upgrade-broken-webhook --wait=false

echo "Success: Pod created."
