#!/bin/bash
kubectl delete namespace upgrade-zombie-volume --ignore-not-found --wait=false
kubectl delete volumeattachment csi-zombie-attachment --ignore-not-found --wait=false
kubectl delete pv zombie-pv --ignore-not-found --wait=false
