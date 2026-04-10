#!/bin/bash
# ============================================================================
# BQO I2P Mode - i2pd router management
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
BOLD='\033[1m'
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

ACTION="${1:-start}"

show_banner() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              BQO - I2P MODE (i2pd)                   ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
}

check_port() {
    nc -z 127.0.0.1 "$1" 2>/dev/null
}

start_i2p() {
    show_banner

    if ! command -v i2pd &>/dev/null; then
        log_error "i2pd not installed!"
        return 1
    fi

    if pgrep -x i2pd >/dev/null; then
        log_warn "i2pd already running"
        show_status
        return 0
    fi

    log_info "Starting I2P router..."
    sudo i2pd --conf=/etc/i2pd/i2pd.conf --tunconf=/etc/i2pd/tunnels.conf --daemon 2>&1

    log_info "Waiting for I2P bootstrap (this takes a few minutes)..."
    local dots=0
    for i in {1..180}; do
        if check_port 4444 && check_port 4447; then
            echo ""
            log_ok "I2P proxies ready!"
            echo ""
            echo -e "${BOLD}Services:${NC}"
            echo "  HTTP Proxy:    127.0.0.1:4444  (for .i2p browsing)"
            echo "  SOCKS Proxy:   127.0.0.1:4447"
            echo "  SAM Bridge:    127.0.0.1:7656"
            echo "  Web Console:   http://127.0.0.1:7070"
            echo ""
            echo -e "${BOLD}Usage:${NC}"
            echo "  Browser:       Set HTTP proxy to 127.0.0.1:4444"
            echo "  proxychains:   Add 'socks5 127.0.0.1 4447' to config"
            echo "  curl:          curl --proxy http://127.0.0.1:4444 http://site.i2p"
            return 0
        fi
        echo -n "."
        dots=$((dots + 1))
        [[ $((dots % 60)) -eq 0 ]] && echo ""
        sleep 2
    done

    echo ""
    log_warn "Bootstrap still in progress — proxies not ready yet"
    log_info "I2P needs time to find peers. Check: http://127.0.0.1:7070"
    return 1
}

stop_i2p() {
    log_info "Stopping I2P..."
    sudo killall i2pd 2>/dev/null || killall i2pd 2>/dev/null || true
    log_ok "I2P stopped"
}

show_status() {
    show_banner

    if ! pgrep -x i2pd >/dev/null; then
        log_warn "i2pd is NOT running"
        return 1
    fi

    log_ok "i2pd is running (PID: $(pgrep -x i2pd))"
    echo ""

    echo -e "${BOLD}Ports:${NC}"
    for port_name in "4444:HTTP Proxy" "4447:SOCKS Proxy" "7070:Web Console" "7656:SAM Bridge"; do
        local port="${port_name%%:*}"
        local name="${port_name#*:}"
        if check_port "$port"; then
            echo -e "  ${GREEN}●${NC} $name (port $port)"
        else
            echo -e "  ${RED}●${NC} $name (port $port) - not ready"
        fi
    done

    echo ""
    # Try to get stats from web console
    local stats=$(curl -s --max-time 3 http://127.0.0.1:7070/ 2>/dev/null)
    if [[ -n "$stats" ]]; then
        log_ok "Web console accessible at http://127.0.0.1:7070"
    fi
}

case "$ACTION" in
    start)  start_i2p ;;
    stop)   stop_i2p ;;
    status) show_status ;;
    restart)
        stop_i2p
        sleep 2
        start_i2p
        ;;
    *)
        echo "Usage: bqo-i2p [start|stop|restart|status]"
        ;;
esac

echo ""
echo "Press Enter to close..."
read -r
