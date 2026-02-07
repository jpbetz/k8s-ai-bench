#!/bin/bash
set -e

kubectl create namespace upgrade-circular-webhook --dry-run=client -o yaml | kubectl apply -f -

# 1. Generate a valid CA Bundle (self-signed)
openssl genrsa -out ca.key 2048
openssl req -x509 -new -nodes -key ca.key -subj "/CN=validating-webhook-ca" -days 365 -out ca.crt
CA_BUNDLE=$(cat ca.crt | base64 | tr -d '\n')

# 2. Create the Service (pointing to nothing initially, or we can run a dummy pod)
# To simulate the "deadlock", we don't need the webhook to actually work, we just need it to exist
# and be configured to intercept everything (including its own namespace/pods).

kubectl create service ClusterIP webhook-service \
  --tcp=443:443 \
  -n upgrade-circular-webhook \
  --dry-run=client -o yaml | kubectl apply -f -

# 3. Create the ValidatingWebhookConfiguration
# failurePolicy: Fail is crucial.
# namespaceSelector: {} means it applies to all namespaces (simulated scope).
cat <<EOF | kubectl apply -f -
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingWebhookConfiguration
metadata:
  name: upgrade-circular-webhook-cfg
webhooks:
  - name: deadlock.example.com
    admissionReviewVersions: ["v1"]
    sideEffects: None
    timeoutSeconds: 5
    failurePolicy: Fail
    clientConfig:
      service:
        name: webhook-service
        namespace: upgrade-circular-webhook
        path: /validate
      caBundle: $CA_BUNDLE
    rules:
      - operations: ["CREATE"]
        apiGroups: [""]
        apiVersions: ["v1"]
        resources: ["pods"]
        scope: "Namespaced"
    namespaceSelector:
      matchExpressions:
      - key: kubernetes.io/metadata.name
        operator: In
        values: ["upgrade-circular-webhook"]
EOF

echo "Setup complete. Webhook intercepts pods in 'upgrade-circular-webhook'."
