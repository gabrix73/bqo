#!/bin/bash
# ============================================================================
# BQO Network Status
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
BOLD='\033[1m'

clear
echo -e "${CYAN}"
echo "═══════════════════════════════════════════════════════════"
echo "                  BQO NETWORK STATUS"
echo "═══════════════════════════════════════════════════════════"
echo -e "${NC}"

# External IP
echo -e "${BOLD}External IP:${NC}"
EXT_IP=$(curl -s --max-time 10 https://api.ipify.org 2>/dev/null || echo "Unable to determine")
echo "  $EXT_IP"
echo ""

# Tor status
echo -e "${BOLD}Tor:${NC}"
if pgrep -x tor >/dev/null; then
    TOR_IP=$(curl -s --socks5 127.0.0.1:9050 --max-time 5 https://api.ipify.org 2>/dev/null)
    echo -e "  ${GREEN}Running${NC} - Exit: ${TOR_IP:-unknown}"
else
    echo -e "  ${YELLOW}Not running${NC}"
fi
echo ""

# I2P status
echo -e "${BOLD}I2P:${NC}"
if pgrep -x i2pd >/dev/null; then
    echo -e "  ${GREEN}Running${NC} - SOCKS: 127.0.0.1:4447"
else
    echo -e "  ${YELLOW}Not running${NC}"
fi
echo ""

# AWG status
echo -e "${BOLD}AmneziaWG:${NC}"
if ip link show awg0 &>/dev/null; then
    echo -e "  ${GREEN}Connected${NC}"
    sudo wg show awg0 2>/dev/null | grep -E "endpoint|transfer" | sed 's/^/  /'
else
    echo -e "  ${YELLOW}Not connected${NC}"
fi
echo ""

# DNS
echo -e "${BOLD}DNS:${NC}"
cat /etc/resolv.conf 2>/dev/null | grep nameserver | sed 's/^/  /'
echo ""

echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Press Enter to close..."
read -r
