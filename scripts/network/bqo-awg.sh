#!/bin/bash
# ============================================================================
# BQO AmneziaWG Mode - Obfuscated WireGuard VPN
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

export WG_QUICK_USERSPACE_IMPLEMENTATION=/usr/local/bin/amneziawg-go

AWG_CONFIG="${HOME}/.awg/awg0.conf"
AWG_INTERFACE="awg0"
ACTION="${1:-status}"

show_banner() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              BQO - AMNEZIAWG MODE                     ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
}

start_awg() {
    show_banner
    
    # Check tools
    if [[ ! -x /usr/local/bin/awg-quick ]]; then
        log_error "awg-quick not found!"
        return 1
    fi
    
    if [[ ! -x /usr/local/bin/amneziawg-go ]]; then
        log_error "amneziawg-go not found!"
        return 1
    fi
    
    log_ok "AmneziaWG tools found"
    
    # Check config
    if [[ ! -f "$AWG_CONFIG" ]]; then
        log_error "Config not found: $AWG_CONFIG"
        echo ""
        echo "Create config: mkdir -p ~/.awg && nano ~/.awg/awg0.conf"
        return 1
    fi
    
    log_ok "Config: $AWG_CONFIG"
    
    # Stop if running
    if ip link show "$AWG_INTERFACE" &>/dev/null; then
        log_warn "Already connected, restarting..."
        sudo /usr/local/bin/awg-quick down "$AWG_CONFIG" 2>/dev/null || true
        sleep 1
    fi
    
    # Start
    log_info "Connecting..."
    if sudo /usr/local/bin/awg-quick up "$AWG_CONFIG" 2>&1; then
        sleep 2
        if ip link show "$AWG_INTERFACE" &>/dev/null; then
            log_ok "Connected!"
            EXT_IP=$(curl -s --max-time 10 https://api.ipify.org 2>/dev/null || echo "unknown")
            log_ok "External IP: $EXT_IP"
        else
            log_error "Interface not created"
            return 1
        fi
    else
        log_error "Connection failed!"
        return 1
    fi
}

stop_awg() {
    show_banner
    log_info "Disconnecting..."
    
    if ip link show "$AWG_INTERFACE" &>/dev/null; then
        sudo /usr/local/bin/awg-quick down "$AWG_CONFIG" 2>/dev/null || \
        sudo ip link delete "$AWG_INTERFACE" 2>/dev/null || true
        sudo pkill -f "amneziawg-go" 2>/dev/null || true
        log_ok "Disconnected"
    else
        log_warn "Not connected"
    fi
}

show_status() {
    show_banner
    
    if ip link show "$AWG_INTERFACE" &>/dev/null; then
        log_ok "Status: CONNECTED"
        echo ""
        sudo /usr/local/bin/awg show "$AWG_INTERFACE" 2>/dev/null || true
        echo ""
        EXT_IP=$(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo "unknown")
        echo "External IP: $EXT_IP"
    else
        log_warn "Status: DISCONNECTED"
    fi
}

case "$ACTION" in
    start) start_awg ;;
    stop) stop_awg ;;
    status|*) show_status ;;
esac

echo ""
echo "Press Enter to close..."
read -r
