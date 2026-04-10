#!/bin/bash
# ============================================================================
# BQO System Init - Service Manager (no systemd)
# Usage: bqo-init [service] [start|stop|restart|status]
#        bqo-init (no args = full system init)
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
BOLD='\033[1m'

log_info() { echo -e "${CYAN}[INIT]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# ---- Service functions ----

svc_start_dnscrypt() {
    if pgrep -x dnscrypt-proxy >/dev/null; then return 0; fi
    log_info "Starting DNSCrypt-proxy..."
    sudo dnscrypt-proxy -config /etc/dnscrypt-proxy/dnscrypt-proxy.toml &
    sleep 1
    pgrep -x dnscrypt-proxy >/dev/null && log_ok "DNSCrypt running" || log_warn "DNSCrypt failed"
}

svc_stop_dnscrypt() {
    sudo killall dnscrypt-proxy 2>/dev/null; log_ok "DNSCrypt stopped"
}

svc_start_tor() {
    if pgrep -x tor >/dev/null; then return 0; fi
    log_info "Starting Tor..."
    sudo tor &
    sleep 2
    pgrep -x tor >/dev/null && log_ok "Tor running (SOCKS :9050)" || log_warn "Tor failed"
}

svc_stop_tor() {
    sudo killall tor 2>/dev/null; log_ok "Tor stopped"
}

svc_start_i2p() {
    if pgrep -x i2pd >/dev/null; then return 0; fi
    log_info "Starting i2pd..."
    sudo i2pd --conf=/etc/i2pd/i2pd.conf --tunconf=/etc/i2pd/tunnels.conf --daemon 2>&1
    sleep 2
    pgrep -x i2pd >/dev/null && log_ok "i2pd running" || log_warn "i2pd failed"
}

svc_stop_i2p() {
    sudo killall i2pd 2>/dev/null; log_ok "i2pd stopped"
}

svc_start_conky() {
    if pgrep -x conky >/dev/null; then return 0; fi
    [[ -f ~/.config/conky/conky.conf ]] && conky -c ~/.config/conky/conky.conf -d 2>/dev/null
}

svc_stop_conky() {
    killall conky 2>/dev/null
}

show_status() {
    echo -e "${BOLD}BQO Service Status:${NC}"
    echo ""
    for svc in dnscrypt-proxy tor i2pd "nym-socks5-client" conky; do
        if pgrep -xf "$svc" >/dev/null 2>&1 || pgrep -f "$svc" >/dev/null 2>&1; then
            local pid=$(pgrep -f "$svc" | head -1)
            echo -e "  ${GREEN}●${NC} $svc (PID $pid)"
        else
            echo -e "  ${RED}●${NC} $svc"
        fi
    done
    echo ""
    echo -e "${BOLD}Network:${NC}"
    echo "  IP: $(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo 'unreachable')"
    cat /etc/resolv.conf 2>/dev/null | grep nameserver | sed 's/^/  DNS: /'
}

# ---- Dispatch ----

SERVICE="${1:-}"
ACTION="${2:-start}"

if [[ -z "$SERVICE" ]]; then
    # Full system init
    log_info "BQO System Initialization..."
    echo ""

    # Fix permissions
    chmod 700 ~/.gnupg 2>/dev/null || true
    chmod 700 ~/.bqo_keys 2>/dev/null || true

    # Start base services
    svc_start_dnscrypt

    # Show MOTD
    [[ -f ~/.config/motd.sh ]] && bash ~/.config/motd.sh

    echo ""
    show_status
    echo ""
    log_ok "BQO ready. Use 'bqo-init <service> start|stop' to manage services."
    log_info "Services: dnscrypt, tor, i2p, conky"
else
    case "$SERVICE" in
        dnscrypt) [[ "$ACTION" == "stop" ]] && svc_stop_dnscrypt || svc_start_dnscrypt ;;
        tor)      [[ "$ACTION" == "stop" ]] && svc_stop_tor || svc_start_tor ;;
        i2p)      [[ "$ACTION" == "stop" ]] && svc_stop_i2p || svc_start_i2p ;;
        conky)    [[ "$ACTION" == "stop" ]] && svc_stop_conky || svc_start_conky ;;
        status)   show_status ;;
        *)        echo "Usage: bqo-init [dnscrypt|tor|i2p|conky|status] [start|stop]" ;;
    esac
fi
