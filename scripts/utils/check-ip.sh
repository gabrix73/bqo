#!/bin/bash
# ============================================================================
# BQO IP Check
# ============================================================================

echo "Checking external IP..."
IP=$(curl -s --max-time 10 https://api.ipify.org 2>/dev/null)
if [[ -n "$IP" ]]; then
    echo "External IP: $IP"
else
    echo "Unable to determine IP"
fi
