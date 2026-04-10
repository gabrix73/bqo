#!/bin/bash
# ============================================================================
# BQO Clearnet Mode - Direct connection
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

log_warn "Switching to CLEARNET mode (direct connection)"
echo ""

# Stop anonymity services
sudo killall tor 2>/dev/null || true
sudo killall i2pd 2>/dev/null || true
sudo awg-quick down awg0 2>/dev/null || true
sudo ip link delete awg0 2>/dev/null || true

# Clear proxy settings
unset ALL_PROXY http_proxy https_proxy HTTPS_PROXY HTTP_PROXY

log_ok "Clearnet mode active"
echo ""

# Show IP
EXT_IP=$(curl -s --max-time 10 https://api.ipify.org 2>/dev/null || echo "unknown")
log_warn "Your real IP is now exposed: $EXT_IP"

echo ""
echo "Press Enter to close..."
read -r
