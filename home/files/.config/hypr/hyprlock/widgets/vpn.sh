#!/bin/sh
# One-line VPN state: Tailscale, WireGuard, NetworkManager VPN, or a tun/wg link.

if command -v tailscale >/dev/null 2>&1; then
    state=$(tailscale status --json 2>/dev/null \
        | tr -d ' \n' \
        | sed -n 's/.*"BackendState":"\([^"]*\)".*/\1/p')
    if [ "$state" = "Running" ]; then
        echo "VPN  ● tailscale"
        exit 0
    fi
fi

if command -v wg >/dev/null 2>&1; then
    iface=$(wg show interfaces 2>/dev/null | awk '{ print $1; exit }')
    if [ -n "$iface" ]; then
        hs=$(wg show "$iface" latest-handshakes 2>/dev/null | awk '$2 > 0 { print $2; exit }')
        now=$(date +%s)
        if [ -n "$hs" ] && [ $((now - hs)) -lt 180 ]; then
            echo "VPN  ● $iface"
        else
            echo "VPN  ○ $iface"
        fi
        exit 0
    fi
fi

vpn=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null \
    | awk -F: 'tolower($2) ~ /vpn|wireguard/ { print $1; exit }')
if [ -n "$vpn" ]; then
    echo "VPN  ● $vpn"
    exit 0
fi

iface=$(ip -br link show 2>/dev/null \
    | awk '$1 ~ /^(proton|tun|tap|wg)/ { print $1; exit }')
if [ -n "$iface" ]; then
    echo "VPN  ● $iface"
    exit 0
fi

echo "VPN  ○ off"
