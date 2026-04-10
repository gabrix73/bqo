#!/bin/bash
# ============================================================================
# BQO Firewall (iptables)
# ============================================================================

MODE="${1:-status}"

case "$MODE" in
    tor)
        echo "Configuring firewall for Tor..."
        sudo iptables -A OUTPUT -o lo -j ACCEPT 2>/dev/null || true
        sudo iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT 2>/dev/null || true
        sudo iptables -A OUTPUT -p tcp --dport 9050 -j ACCEPT 2>/dev/null || true
        echo "Tor firewall rules applied"
        ;;
    clearnet)
        echo "Clearing firewall rules..."
        sudo iptables -F OUTPUT 2>/dev/null || true
        sudo iptables -P OUTPUT ACCEPT 2>/dev/null || true
        echo "Clearnet mode"
        ;;
    status)
        echo "Current iptables rules:"
        sudo iptables -L OUTPUT -n -v 2>/dev/null || echo "(no access)"
        ;;
    *)
        echo "Usage: $0 {tor|clearnet|status}"
        ;;
esac
