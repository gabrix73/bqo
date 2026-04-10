#!/bin/bash
# ============================================================================
# BQO Nym Mixnet Mode - Enhanced
# ============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
BOLD='\033[1m'
log_info() { echo -e "${CYAN}[INFO]${NC} $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

ACTION="${1:-start}"
NYM_DIR="${HOME}/.nym"
NYM_BIN="/usr/local/bin/nym-socks5-client"
NYM_ID="bqo"
NYM_SOCKS_PORT=1080
PROXYCHAINS_CONF="/tmp/proxychains-nym.conf"

# Default Nym Network Requester (NymConnect compatible)
# This is the official Nym network requester for open proxy access
NYM_PROVIDER="${NYM_PROVIDER:-ExDMhMgGPMEJMBN28My47Vy1sNjaMqJMgjjGLqn24Lsg.CsGjBRCfCaEe6AaGxJHPN6M3pp8Wu4E2HgP6MJPLAS4q@2BuMSfMW3zpeAMocdpGdVfzLHAuzsMQBEiMmJ9RLaUPF}"

show_banner() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║              BQO - NYM MIXNET MODE                   ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
}

check_binary() {
    if [[ ! -x "$NYM_BIN" ]]; then
        log_error "Nym SOCKS5 client not found at $NYM_BIN"
        echo "Download from: https://github.com/nymtech/nym/releases"
        return 1
    fi
    return 0
}

is_initialized() { [[ -d "$NYM_DIR/socks5-clients/$NYM_ID" ]]; }
is_running() { pgrep -f "nym-socks5-client.*run" >/dev/null 2>&1; }

create_proxychains_conf() {
    cat > "$PROXYCHAINS_CONF" << PCEOF
# BQO Nym proxychains config
strict_chain
proxy_dns
tcp_read_time_out 15000
tcp_connect_time_out 8000
[ProxyList]
socks5 127.0.0.1 $NYM_SOCKS_PORT
PCEOF
    log_info "Proxychains config: $PROXYCHAINS_CONF"
}

do_init() {
    check_binary || return 1

    if is_initialized; then
        log_warn "Nym client '$NYM_ID' already initialized"
        read -p "Re-initialize? (y/N): " confirm
        [[ "$confirm" != "y" && "$confirm" != "Y" ]] && return 0
        rm -rf "$NYM_DIR/socks5-clients/$NYM_ID"
    fi

    log_info "Initializing Nym SOCKS5 client..."
    log_info "Provider: ${NYM_PROVIDER:0:20}..."
    $NYM_BIN init --id "$NYM_ID" --provider "$NYM_PROVIDER" --latency-based-selection 2>&1
    local rc=$?

    if [[ $rc -eq 0 ]] && is_initialized; then
        log_ok "Initialized successfully"
        do_info
    else
        log_error "Initialization failed (exit: $rc)"
        echo ""
        echo "You can set a custom provider:"
        echo "  export NYM_PROVIDER='address@gateway'"
        echo "  bqo-nym init"
        echo ""
        echo "Find providers: https://explorer.nymtech.net"
        return 1
    fi
}

start_nym() {
    show_banner
    check_binary || return 1

    if is_running; then
        log_warn "Nym already running"
        show_status
        return 0
    fi

    if ! is_initialized; then
        log_info "First run — initializing..."
        do_init || return 1
    fi

    log_info "Starting Nym SOCKS5 client..."
    $NYM_BIN run --id "$NYM_ID" > /tmp/nym-socks5.log 2>&1 &
    local NYM_PID=$!

    log_info "Connecting to mixnet (PID: $NYM_PID)..."
    for i in {1..60}; do
        if ! kill -0 $NYM_PID 2>/dev/null; then
            echo ""
            log_error "Nym process died. Log:"
            tail -10 /tmp/nym-socks5.log 2>/dev/null
            return 1
        fi
        if nc -z 127.0.0.1 $NYM_SOCKS_PORT 2>/dev/null; then
            echo ""
            log_ok "Nym SOCKS5 ready on 127.0.0.1:$NYM_SOCKS_PORT"

            log_info "Testing mixnet..."
            local test_ip=$(curl -s --socks5 127.0.0.1:$NYM_SOCKS_PORT --max-time 20 https://api.ipify.org 2>/dev/null)
            if [[ -n "$test_ip" ]]; then
                log_ok "Mixnet working — exit IP: $test_ip"
            else
                log_warn "SOCKS open but connectivity test failed (mixnet may need more time)"
            fi

            create_proxychains_conf
            echo ""
            echo -e "${BOLD}Usage:${NC}"
            echo "  SOCKS5:       127.0.0.1:$NYM_SOCKS_PORT"
            echo "  proxychains:  proxychains4 -f $PROXYCHAINS_CONF curl https://example.com"
            echo "  curl:         curl --socks5 127.0.0.1:$NYM_SOCKS_PORT https://example.com"
            return 0
        fi
        echo -n "."
        sleep 2
    done
    echo ""
    log_error "Connection timeout. Log: tail -20 /tmp/nym-socks5.log"
    kill $NYM_PID 2>/dev/null
    return 1
}

stop_nym() {
    log_info "Stopping Nym..."
    pkill -f "nym-socks5-client" 2>/dev/null || true
    sleep 1
    pkill -9 -f "nym-socks5-client" 2>/dev/null || true
    log_ok "Nym stopped"
}

show_status() {
    show_banner
    if ! is_running; then
        log_warn "Nym is NOT running"
        return 1
    fi
    local pid=$(pgrep -f "nym-socks5-client" | head -1)
    log_ok "Nym running (PID: $pid)"
    if nc -z 127.0.0.1 $NYM_SOCKS_PORT 2>/dev/null; then
        echo -e "  ${GREEN}●${NC} SOCKS5: 127.0.0.1:$NYM_SOCKS_PORT"
    else
        echo -e "  ${RED}●${NC} SOCKS5: not ready"
    fi
    local uptime=$(ps -o etime= -p "$pid" 2>/dev/null | tr -d ' ')
    [[ -n "$uptime" ]] && echo "  Uptime: $uptime"
    [[ -f /tmp/nym-socks5.log ]] && echo "" && echo -e "${BOLD}Recent log:${NC}" && tail -5 /tmp/nym-socks5.log | sed 's/^/  /'
}

do_info() {
    show_banner
    check_binary || return 1
    if ! is_initialized; then
        log_warn "Not initialized. Run: bqo-nym init"
        return 1
    fi
    echo -e "${BOLD}Nym Client:${NC}"
    echo "  ID: $NYM_ID"
    local cfg="$NYM_DIR/socks5-clients/$NYM_ID/config/config.toml"
    if [[ -f "$cfg" ]]; then
        local addr=$(grep -m1 "^id" "$cfg" 2>/dev/null | cut -d'"' -f2)
        [[ -n "$addr" ]] && echo "  Address: $addr"
        local gw=$(grep -m1 "gateway_id" "$cfg" 2>/dev/null | cut -d'"' -f2)
        [[ -n "$gw" ]] && echo "  Gateway: $gw"
    fi
    $NYM_BIN --version 2>&1 | head -1 | sed 's/^/  Version: /'
}

case "$ACTION" in
    start)   start_nym ;;
    stop)    stop_nym ;;
    restart) stop_nym; sleep 2; start_nym ;;
    status)  show_status ;;
    info)    do_info ;;
    init)    do_init ;;
    *)
        echo "Usage: bqo-nym [start|stop|restart|status|info|init]"
        echo ""
        echo "Set custom provider: export NYM_PROVIDER='addr@gw'"
        ;;
esac

echo ""
echo "Press Enter to close..."
read -r
