#!/bin/bash
# ============================================================================
# BQO Tor Mode
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

ACTION="${1:-start}"

start_tor() {
    log_info "Starting Tor..."
    
    # Stop existing
    sudo killall tor 2>/dev/null || true
    sleep 1
    
    # Start Tor
    sudo tor &
    
    log_info "Waiting for Tor to bootstrap..."
    for i in {1..60}; do
        if curl -s --socks5 127.0.0.1:9050 --max-time 5 https://check.torproject.org/api/ip 2>/dev/null | grep -q "true"; then
            log_ok "Tor connected!"
            echo ""
            TOR_IP=$(curl -s --socks5 127.0.0.1:9050 https://api.ipify.org 2>/dev/null)
            log_ok "Exit IP: $TOR_IP"
            
            # Configure environment
            export ALL_PROXY=socks5://127.0.0.1:9050
            export http_proxy=socks5://127.0.0.1:9050
            export https_proxy=socks5://127.0.0.1:9050
            
            log_ok "Proxy configured"
            return 0
        fi
        echo -n "."
        sleep 1
    done
    
    log_error "Tor bootstrap timeout"
    return 1
}

stop_tor() {
    log_info "Stopping Tor..."
    sudo killall tor 2>/dev/null || true
    unset ALL_PROXY http_proxy https_proxy
    log_ok "Tor stopped"
}

case "$ACTION" in
    start) start_tor ;;
    stop) stop_tor ;;
    *) echo "Usage: bqo-tor [start|stop]" ;;
esac

echo ""
echo "Press Enter to close..."
read -r
