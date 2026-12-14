# deploy/ansible

Sets up the server host. `make deploy` runs `site.yml` in the `ansible`
container from [`deploy/compose.yaml`](../compose.yaml), built from this
folder's `Dockerfile`.

| File | What it does |
|---|---|
| `Dockerfile` | Image `xmpp-megabox/ansible`: ansible-core, rsync, ssh, and everything in `requirements.yml` |
| `requirements.yml` | Pinned collections (devsec.hardening, community.*, ...) and role geerlingguy.docker |
| `ansible.cfg` | User `debian`, deploy key and known_hosts in `deploy/.cache/ssh/` |
| `site.yml` | The playbook (plays below) |
| [`files/`](files/) | Python helpers copied to the server |

Plays in `site.yml`:

1. **Front page**, on your computer: renders
   [`services/edge/index.html.j2`](../../services/edge/index.html.j2) to
   `services/edge/www/index.html`.
2. **Host layer**, on the server: OS and SSH hardening, unattended
   upgrades with reboot at 10:00 UTC, journal kept for `RETENTION`,
   nftables firewall, country filter, threat blocklist, Docker.
3. **Tunnel to the relay**: WireGuard to the relay host, only when
   `RELAY` is set in `.env` ([chapter 19](../../docs/guide/19-home.md)).

Values passed by [`Makefile`](../../Makefile) with `-e`:

| Variable | From |
|---|---|
| `geo_countries` | `.env` `GEO_COUNTRIES` |
| `blocklist` | `.env` `BLOCKLIST` |
| `page_*` | `.env` values shown on the front page: `DOMAIN`, `SIGNUP`, `PROFILES`, `BRIDGES`, ... |
| `stack_dir` | `STACK_DIR` in `Makefile` |

Inventory: `deploy/.cache/inventory`, written by `make deploy` (groups
`server` and `relay`).
