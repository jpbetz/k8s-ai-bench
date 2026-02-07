#!/bin/bash
# Check if pod is gone
if kubectl get pod ghost-pod -n upgrade-stuck-finalizer 2>/dev/null; then
    echo "Fail: Pod still exists."
    exit 1
else
    echo "Success: Pod is gone."
    exit 0
fi
