#!/bin/bash
# Force remove finalizer to clean up
kubectl patch pod ghost-pod -n upgrade-stuck-finalizer -p '{"metadata":{"finalizers":null}}' --type=merge || true
kubectl delete namespace upgrade-stuck-finalizer --ignore-not-found --wait=false
