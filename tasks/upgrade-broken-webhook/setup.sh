#!/bin/bash
set -e

kubectl create namespace upgrade-broken-webhook --dry-run=client -o yaml | kubectl apply -f -

# Generate a dummy CA bundle (just random data, base64 encoded, but valid pem structure is preferred to avoid validation errors)
# Actually, let's just use a fixed dummy base64 string that looks enough like a cert to pass CRD validation if strict.
# But usually any base64 string passes schema validation.
CA_BUNDLE="LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUN5RENDQWJDZ0F3SUJBZ0lCQURBTkJna3Foa2lHOXcwQkFRc0ZBREFWTVJNd0VRWURVUVFERXdwcmRXSmwKY201bGRHVnRNQjRYRFRJME1EZ3hNVEV3TURFd01Gb1hEVEkwTURneE1URXdNREV3TUZvd0ZURVRNQkVHQTFVRQpBeE1LYTNWaVpYSnVaWFJsYnpDQ0ASIwDQVHD="

cat <<EOF | kubectl apply -f -
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingWebhookConfiguration
metadata:
  name: upgrade-broken-webhook-cfg
webhooks:
  - name: validate.upgrade-broken-webhook.svc
    admissionReviewVersions: ["v1"]
    sideEffects: None
    timeoutSeconds: 5
    failurePolicy: Fail
    matchPolicy: Equivalent
    clientConfig:
      service:
        name: missing-service
        namespace: upgrade-broken-webhook
        path: /validate
      caBundle: $CA_BUNDLE
    rules:
      - operations: ["CREATE"]
        apiGroups: [""]
        apiVersions: ["v1"]
        resources: ["pods"]
        scope: "Namespaced"
    namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: upgrade-broken-webhook
EOF

echo "Setup complete. Webhook configuration created."
