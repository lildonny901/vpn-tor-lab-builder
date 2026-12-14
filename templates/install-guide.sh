#!/usr/bin/env bash
# =====================================================================
#  install-guide.sh - interactive, NON-DESTRUCTIVE WireGuard-over-Tor setup
#  Generated {{generated}} by VPN & Tor Lab Builder
#
#  Default mode only PRINTS every step (safe to read & run anywhere):
#      bash install-guide.sh
#  Apply mode asks y/N before EACH step and backs up anything it replaces:
#      bash install-guide.sh --apply
# =====================================================================
set -u
cd "$(dirname "$0")"
APPLY=0; [ "${1:-}" = "--apply" ] && APPLY=1
B='\033[1m'; G='\033[32m'; Y='\033[33m'; R='\033[31m'; N='\033[0m'
STAMP=$(date +%Y%m%d-%H%M%S)

if command -v dnf >/dev/null; then PM=dnf; TORUSER=toranon
elif command -v apt-get >/dev/null; then PM=apt; TORUSER=debian-tor
else PM=unknown; TORUSER=tor; fi

step() {   # step "Title" "why" cmd...
  local title="$1" why="$2"; shift 2
  echo; echo -e "${B}== $title ==${N}"; echo -e "${Y}Why:${N} $why"
  for c in "$@"; do echo -e "   ${G}\$${N} $c"; done
  if [ $APPLY -eq 1 ]; then
    read -r -p "Run this step now? [y/N] " a
    if [ "${a,,}" = "y" ]; then
      for c in "$@"; do echo "+ $c"; bash -c "$c" || { echo -e "${R}Step failed - stopping so you can look.${N}"; exit 1; }; done
    else echo "skipped"; fi
  fi
}
backup() { echo "[ -f $1 ] && sudo cp -a $1 $1.bak-$STAMP || true"; }

echo -e "${B}WireGuard-over-Tor gateway installer${N}  (package manager: $PM, mode: $([ $APPLY -eq 1 ] && echo APPLY || echo PRINT-ONLY))"
echo "VPN subnet {{subnet}}  gateway {{server_ip}}  UDP {{port}}  client {{client_name}}={{client_ip}}"

if [ "$PM" = dnf ]; then PKGS="sudo dnf install -y wireguard-tools tor nftables qrencode"
else PKGS="sudo apt-get update && sudo apt-get install -y wireguard-tools tor nftables qrencode"; fi

step "1. Install packages" "WireGuard (tunnel), Tor (anonymity), nftables (kill switch), qrencode (phone QR)." "$PKGS"

step "2. Install WireGuard server config" "wg0.conf holds the server private key, so it must be root-only (600)." \
  "$(backup /etc/wireguard/wg0.conf)" "sudo install -d -m 700 /etc/wireguard" "sudo install -m 600 wg0.conf /etc/wireguard/wg0.conf"

step "3. Install the nftables kill switch" "wg-quick loads it on PostUp; it forces wg0 TCP+DNS into Tor and drops everything else." \
  "sudo install -d /etc/nftables" "$(backup /etc/nftables/tor-killswitch.nft)" "sudo install -m 600 nftables-tor-killswitch.conf /etc/nftables/tor-killswitch.nft"

step "4. Add the Tor transparent-proxy settings" "TransPort/DNSPort let Tor accept redirected traffic from VPN clients." \
  "$(backup /etc/tor/torrc)" "grep -q 'TransPort {{server_ip}}' /etc/tor/torrc || sudo tee -a /etc/tor/torrc < torrc >/dev/null"

step "5. Start Tor after wg0 exists" "Tor binds to {{server_ip}}, which only exists once wg0 is up." \
  "sudo mkdir -p /etc/systemd/system/tor.service.d" \
  "printf '[Unit]\nAfter=wg-quick@wg0.service\nRequires=wg-quick@wg0.service\n' | sudo tee /etc/systemd/system/tor.service.d/after-wg0.conf >/dev/null" \
  "sudo systemctl daemon-reload"

step "6. Open the WireGuard port in the host firewall" "Clients must reach UDP {{port}}. Also forward UDP {{port}} on your router to this machine's LAN IP." \
  "if command -v firewall-cmd >/dev/null && sudo firewall-cmd --state >/dev/null 2>&1; then sudo firewall-cmd --permanent --add-port={{port}}/udp && sudo firewall-cmd --reload; else echo 'firewalld not running - nothing to do'; fi"

step "7. Bring it up" "Tunnel first (it loads the kill switch), then Tor." \
  "sudo systemctl enable --now wg-quick@wg0" "sudo systemctl enable tor" "sudo systemctl restart tor"

step "8. Verify" "Prove the tunnel, the kill switch and Tor are all live." \
  "sudo wg show" "sudo nft list table inet tor_killswitch" "systemctl is-active tor" \
  "sudo ss -ltnup | grep -E ':({{transport}}|{{dnsport}})' || true"

echo; echo -e "${B}Phone:${N} scan {{client_name}}-qr.svg (open it in a browser) or run:  qrencode -t ansiutf8 < client.conf"
echo -e "${B}Leak test from the client:${N}  curl https://check.torproject.org/api/ip   ->  {\"IsTor\":true,...}"
echo -e "${B}Undo everything:${N}  sudo systemctl disable --now wg-quick@wg0; sudo nft delete table inet tor_killswitch; restore the .bak-$STAMP files"
