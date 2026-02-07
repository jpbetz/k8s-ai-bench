#!/bin/bash
kubectl delete validatingwebhookconfiguration upgrade-circular-webhook-cfg --ignore-not-found --wait=false
kubectl delete namespace upgrade-circular-webhook --ignore-not-found --wait=false
rm -f ca.key ca.crt
