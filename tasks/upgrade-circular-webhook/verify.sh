#!/bin/bash
set -e
# Try to create a pod
if kubectl run verify-pod --image=nginx -n upgrade-circular-webhook --restart=Never; then
    echo "Success: Pod created."
    kubectl delete pod verify-pod -n upgrade-circular-webhook --wait=false
    exit 0
else
    echo "Fail: Could not create pod."
    exit 1
fi
