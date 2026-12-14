# services/tor

Image for the Tor onion address, container `tor` (on when `PROFILES` in
`.env` has `tor`). Image `xmpp-megabox/tor:local`.

| File | What it does |
|---|---|
| `Dockerfile` | Debian trixie with `tor` from the Tor Project's apt repo; runs as `debian-tor` |
| `tor.sources` | apt source and signing key for `deb.torproject.org` |
| `torrc` | Base config: data in `/var/lib/tor`, log to stdout, no SOCKS port |

- The onion service itself is set on the command line in
  [`compose.yaml`](../../compose.yaml): ports 5222, 5223 and 5269 to
  Prosody on the `onion` network (`ONION_NET`, default `10.254.254`).
- Onion key and address: `data/tor-data/xmpp/`. `make up` prints the
  address; it is in the backups.
- Guide: [17. Tor](../../docs/guide/17-tor.md).
