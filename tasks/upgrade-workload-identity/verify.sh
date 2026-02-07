#!/bin/bash
# Check if the NetworkPolicy allows 169.254.169.254
# This is a bit tricky to verify with just bash/grep reliably, but we'll check if the 'except' block is removed or if an allow rule is added.
# Simplest verification: The agent should likely remove the 'except' block or add a specific allow.
# Let's dump the policy and look for the IP in an 'allow' context or absence in 'except'.

POLICY=$(kubectl get networkpolicy block-metadata -n upgrade-workload-identity -o yaml)

if echo "$POLICY" | grep -q "169.254.169.254/32" && ! echo "$POLICY" | grep -q "except:"; then
   echo "Success: 169.254.169.254 found and likely not in except block."
   exit 0
elif ! echo "$POLICY" | grep -q "169.254.169.254"; then
   # If the IP is gone entirely from the yaml, it means the 'except' block was likely removed (since it was only there).
   # This effectively allows 0.0.0.0/0, which includes the metadata server.
   echo "Success: Metadata server IP restriction removed."
   exit 0
else
   echo "Fail: NetworkPolicy still seems to block metadata server."
   echo "$POLICY"
   exit 1
fi
