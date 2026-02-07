#!/bin/bash
kubectl delete namespace upgrade-broken-webhook --ignore-not-found --wait=false
kubectl delete validatingwebhookconfiguration upgrade-broken-webhook-cfg --ignore-not-found --wait=false
