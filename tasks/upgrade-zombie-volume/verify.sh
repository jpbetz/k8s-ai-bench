#!/bin/bash
if kubectl get volumeattachment csi-zombie-attachment 2>/dev/null; then
    echo "Fail: VolumeAttachment still exists."
    exit 1
else
    echo "Success: VolumeAttachment deleted."
    exit 0
fi
