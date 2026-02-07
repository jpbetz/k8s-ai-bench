#!/bin/bash
kubectl delete namespace upgrade-safe-to-evict --ignore-not-found --wait=false
