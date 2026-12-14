# ZenVPN Mini-VPN Lab Kit

Build a WireGuard-style VPN yourself, in ~300 lines of readable Python, to see exactly how
a real VPN works: a virtual NIC, a key exchange, authenticated encryption, UDP transport,
NAT, and (optionally) an exit through Tor.

> This is a **learning project**. It uses the same building blocks as WireGuard
> (X25519, HKDF-SHA256, ChaCha20-Poly1305, 64-bit counters) from the audited
> 'cryptography' library, but the protocol itself is not audited, has no rekeying,
> no cookie/DoS protection and no identity hiding. Use real WireGuard for real privacy.

## Files
| File | What it is |
|---|---|
| keygen.py | Makes X25519 keypairs (server.key/.pub, client.key/.pub) |
| server.py | VPN server: TUN zen0 10.99.0.1/24, UDP 51900 |
| client.py | VPN client: TUN zen0 10.99.0.2/24, optional --route-all |
| GO-OUTLINE.md | The same design sketched in Go for speed |

## 0. Requirements (both machines, e.g. Raspberry Pi = server, Kali laptop = client)
    sudo dnf install python3-cryptography      # Fedora
    sudo apt install python3-cryptography      # Debian / Kali / Raspberry Pi OS

## 1. Keys
    python3 keygen.py server        # on the server
    python3 keygen.py client        # on the client
Copy **client.pub** to the server and **server.pub** to the client (public keys only).

## 2. Run the server (lesson 1-4)
    sudo python3 server.py --key server.key --peer "$(cat client.pub)=10.99.0.2"
Open the port if a firewall is on:  'sudo firewall-cmd --add-port=51900/udp'  or  'sudo ufw allow 51900/udp'

## 3. Run the client
    sudo python3 client.py --server SERVER_IP:51900 --key client.key --server-pub server.pub
    ping 10.99.0.1                  # works = you built a VPN!
Watch it on the wire:  'sudo tcpdump -ni any udp port 51900 -X'  -> only random-looking bytes.

## 4. Lesson 5 - send ALL traffic through the server (IP forwarding + NAT)
On the server (replace eth0 with its internet-facing interface):
    sudo sysctl -w net.ipv4.ip_forward=1
    sudo nft add table ip zenvpn
    sudo nft add chain ip zenvpn post '{ type nat hook postrouting priority srcnat; }'
    sudo nft add rule  ip zenvpn post ip saddr 10.99.0.0/24 oifname "eth0" masquerade
On the client add '--route-all'. Check with 'curl ifconfig.me' -> shows the server's public IP.

## 5. Lesson 6 - exit through Tor instead (zen0 -> TransPort/DNSPort)
/etc/tor/torrc on the server:
    VirtualAddrNetworkIPv4 10.192.0.0/10
    AutomapHostsOnResolve 1
    TransPort 10.99.0.1:9040
    DNSPort 10.99.0.1:5353
Then redirect + kill switch (no NAT to the ISP for zen0):
    sudo nft add table inet zentor
    sudo nft add chain inet zentor pre '{ type nat hook prerouting priority dstnat; }'
    sudo nft add rule  inet zentor pre iifname "zen0" meta nfproto ipv4 udp dport 53 redirect to :5353
    sudo nft add rule  inet zentor pre iifname "zen0" meta nfproto ipv4 meta l4proto tcp redirect to :9040
    sudo nft add chain inet zentor fwd '{ type filter hook forward priority filter; }'
    sudo nft add rule  inet zentor fwd iifname "zen0" drop
    sudo systemctl restart tor
Client (with --route-all, and nameserver 10.99.0.1 in /etc/resolv.conf):
    curl https://check.torproject.org/api/ip      ->  {"IsTor":true,...}

## Undo
    Ctrl+C on both sides (the client removes its routes),  sudo ip link del zen0,
    sudo nft delete table ip zenvpn ; sudo nft delete table inet zentor

## Packet formats
    HELLO   0x01 | client static pub (32) | client ephemeral pub (32) | AEAD(timestamp) (8+16)
    WELCOME 0x02 | server ephemeral pub (32) | AEAD("WELCOME") (7+16)
    DATA    0x04 | counter (8, big-endian) | ChaCha20-Poly1305(inner IP packet) (+16 tag)
