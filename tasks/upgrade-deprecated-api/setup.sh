#!/bin/bash
set -e

kubectl create namespace upgrade-deprecated-api --dry-run=client -o yaml | kubectl apply -f -

# Simulate a log entry about deprecated API usage
kubectl create configmap audit-logs \
  --from-literal=log="2026-02-04T12:00:00Z warning: usage of deprecated API 'batch/v1beta1' CronJob by user-agent 'CI-CD-Pipeline/v1.0' in namespace 'app-prod'" \
  -n upgrade-deprecated-api --dry-run=client -o yaml | kubectl apply -f -

echo "Setup complete. Logs simulated."

