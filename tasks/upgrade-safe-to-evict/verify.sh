#!/bin/bash
# Check for the annotation "cluster-autoscaler.kubernetes.io/safe-to-evict": "true"
ANNOTATION=$(kubectl get pod local-storage-pod -n upgrade-safe-to-evict -o jsonpath='{.metadata.annotations.cluster-autoscaler\.kubernetes\.io/safe-to-evict}')

if [ "$ANNOTATION" == "true" ]; then
    echo "Success: Annotation present."
    exit 0
else
    echo "Fail: Annotation missing or incorrect (Found: '$ANNOTATION')."
    exit 1
fi
