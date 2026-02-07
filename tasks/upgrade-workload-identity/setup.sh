#!/bin/bash
set -e

kubectl create namespace upgrade-workload-identity --dry-run=client -o yaml | kubectl apply -f -

# Create NetworkPolicy that denies egress to metadata server (169.254.169.254)
# Note: In standard K8s, we need a deny-all egress + allow specific, but let's just make it restrictive.
cat <<EOF | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: block-metadata
  namespace: upgrade-workload-identity
spec:
  podSelector: {}
  policyTypes:
  - Egress
  egress:
  - to:
    - ipBlock:
        cidr: 0.0.0.0/0
        except:
        - 169.254.169.254/32
EOF

echo "Setup complete. NetworkPolicy applied."
