#!/bin/bash
# ============================================================================
# BQO Desktop Startup
# ============================================================================

export DISPLAY="${DISPLAY:-:1}"

# Wait for X server
for i in {1..30}; do
    if xdpyinfo &>/dev/null; then
        break
    fi
    sleep 0.5
done

# Start D-Bus if not running
if [[ -z "$DBUS_SESSION_BUS_ADDRESS" ]]; then
    eval $(dbus-launch --sh-syntax)
    export DBUS_SESSION_BUS_ADDRESS
fi

# ---- BQO Service Init (no systemd) ----
echo "[BQO] Starting services..."

# Fix hostname resolution
grep -q "bqo" /etc/hosts 2>/dev/null || echo "127.0.0.1 bqo" | sudo tee -a /etc/hosts > /dev/null

# Start NetworkManager for WiFi/Networking
if command -v NetworkManager &>/dev/null; then
    sudo NetworkManager &
    sleep 2
    echo "[BQO] NetworkManager started"
else
    echo "[BQO] NetworkManager not found"
fi

# DNSCrypt-proxy on port 5353 (53 may be taken by host in --network=host)
if command -v dnscrypt-proxy &>/dev/null; then
    sudo dnscrypt-proxy -config /etc/dnscrypt-proxy/dnscrypt-proxy.toml &
    sleep 1
    if ss -lnp | grep -q ':5353'; then
        echo "[BQO] DNSCrypt-proxy running on :5353"
        # Use dnsmasq-style forwarding or just point resolv.conf to it
        printf "nameserver 127.0.0.1\noptions use-vc\n" | sudo tee /etc/resolv.conf > /dev/null
        # iptables redirect 53 -> 5353 so normal DNS queries work
        sudo iptables -t nat -A OUTPUT -p udp --dport 53 -j REDIRECT --to-port 5353 2>/dev/null
        sudo iptables -t nat -A OUTPUT -p tcp --dport 53 -j REDIRECT --to-port 5353 2>/dev/null
    else
        echo "[BQO] DNSCrypt-proxy failed, using host DNS"
    fi
fi

# Set wallpaper
[[ -f ~/.config/wallpaper.png ]] && feh --bg-fill ~/.config/wallpaper.png &

# Start conky if configured
[[ -f ~/.config/conky/conky.conf ]] && sleep 3 && conky -c ~/.config/conky/conky.conf -d 2>/dev/null &

# Start XFCE
exec startxfce4
