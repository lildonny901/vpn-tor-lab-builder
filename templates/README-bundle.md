# WireGuard-over-Tor Gateway Bundle - {{client_name}}

Generated {{generated}} by **VPN & Tor Lab Builder**.

| File | Goes to | What it does |
|---|---|---|
| wg0.conf | /etc/wireguard/wg0.conf (mode 600) | WireGuard server, gateway address {{server_ip}}, UDP {{port}} |
| torrc | append to /etc/tor/torrc | TransPort {{transport}} + DNSPort {{dnsport}} on {{server_ip}} |
| nftables-tor-killswitch.conf | /etc/nftables/tor-killswitch.nft | Forces wg0 TCP+DNS into Tor, drops everything else |
| client.conf | your phone / laptop | Client {{client_ip}}, routes 0.0.0.0/0 and ::/0 into the tunnel |
| {{client_name}}-qr.svg | open & scan | WireGuard app -> + -> Scan QR code |
| install-guide.sh | run on the gateway | Prints every step; --apply asks before each one |

## Quick start
    unzip wg-tor-gateway-{{client_name}}.zip && cd wg-tor-gateway-{{client_name}}
    bash install-guide.sh            # read the plan (changes nothing)
    bash install-guide.sh --apply    # do it, one confirmed step at a time

## Golden rules
1. This is a Tor **client** gateway. Never run a Tor exit relay on a home connection.
2. Only **TCP + DNS** cross Tor. UDP (games, VoIP, QUIC/HTTP3) is dropped on purpose.
3. The server public key is {{server_pub}}. Private keys and the preshared key live only in
   wg0.conf / client.conf. If a file leaks, generate a new bundle.
4. Forward **UDP {{port}}** on your router to the gateway, and point Endpoint ({{endpoint_fmt}}) at your
   public IP or a dynamic-DNS name.

## Verify
    sudo wg show                                  # latest handshake should be seconds ago
    sudo nft list table inet tor_killswitch       # counters climb when leaks are blocked
    curl https://check.torproject.org/api/ip      # from the client: "IsTor":true
    dig +short whoami.akamai.net                  # from the client: a Tor exit, not your ISP resolver
