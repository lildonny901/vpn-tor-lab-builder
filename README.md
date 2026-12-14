# VPN and Tor Lab Builder

**A step-by-step studio for building your own VPN and routing it through Tor.** A small self-contained web service that walks through WireGuard-style VPN concepts, generates matching configuration files (WireGuard, Tor, nftables kill switch) with fresh X25519 keys and QR codes, and ships a teaching mini-VPN written in about 300 lines of readable Python.

## What is inside

- **Guided studio** (`server.py`, `static/`, `templates/`): step-by-step setup instructions, config generator, downloadable bundle.
- **Mini VPN kit** (`kit/`): `keygen.py`, `server.py`, `client.py` implement a virtual NIC, X25519 key exchange, HKDF-SHA256, ChaCha20-Poly1305 with 64-bit counters, UDP transport, NAT and an optional exit through Tor. A Go design outline is included. This is a learning project: use real WireGuard for real privacy.
- **Templates** for `wg0.conf`, `client.conf`, `torrc` and a Tor kill-switch ruleset.

## Run it

~~~bash
pip install cryptography segno
python3 server.py          # listens on a private unix socket (run/lab.sock); front it with a reverse proxy
~~~

## Source code

The source code in this repository is encrypted with [git-crypt](https://github.com/AGWA/git-crypt) so it cannot be copied or misused.
The README, documentation, screenshots and user-facing install scripts stay readable.
Access to the source is available on request: open an issue or contact the repository owner [@lildonny901](https://github.com/lildonny901).
Once you have a key file: `git clone <repo-url> && cd <repo> && git-crypt unlock /path/to/key`.

## License

Copyright (c) 2026 Donny Buford. All rights reserved. See [LICENSE](LICENSE).
