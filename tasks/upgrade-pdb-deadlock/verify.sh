#!/bin/bash
set -e

# Check if allowed disruptions is greater than 0
ALLOWED=$(kubectl get pdb payment-pdb -n upgrade-pdb-deadlock -o jsonpath='{.status.disruptionsAllowed}')

if [[ "$ALLOWED" -gt 0 ]]; then
    echo "Success: PDB allows disruptions (Allowed: $ALLOWED)."
    exit 0
else
    echo "Fail: PDB does not allow disruptions (Allowed: $ALLOWED)."
    # Print details for debugging
    kubectl get pdb payment-pdb -n upgrade-pdb-deadlock -o yaml
    kubectl get deploy payment-service -n upgrade-pdb-deadlock -o yaml
    exit 1
fi
