# deploy/ansible/files

Python scripts that [`site.yml`](../site.yml) copies to
`/usr/local/sbin/` on the server. Full usage is in each file's
docstring.

| File | Installed as | What it does |
|---|---|---|
| `nftset-load.py` | `geo-load` and `xmpp-blocklist-load` | Loads a list into nftables. The installed name picks the table: `inet geo` (country allow list) or `inet block` (threat blocklist). Subcommands: `load`, `commit`, `rollback`, `check`, `verify`, `status`, `off`, `watchdog` |
| `geo-refresh.py` | `geo-refresh` | Daily: exports the countries in `CODES` from the `location` database, then runs `geo-load load new/` |
| `blocklist-refresh.py` | `xmpp-blocklist-refresh` | Daily: downloads FireHOL level 1, IPsum level 3, CINS and AbuseIPDB lists, drops Tor exits, keeps addresses inside the country list, then runs `xmpp-blocklist-load load new/` |

Values:

- `/etc/default/xmpp-geo`: `CODES` (from `.env` `GEO_COUNTRIES`), `WAN`.
- `/etc/default/xmpp-blocklist`: `BLOCKLIST` (from `.env` `BLOCKLIST`),
  `CAP`, `WAN`.
- Lists live in `/var/lib/xmpp-geo/` and `/var/lib/xmpp-blocklist/`
  (`current/`, `new/`).
- `/var/lib/xmpp-geo/current` is also mounted into the `edge` container
  ([`compose.yaml`](../../../compose.yaml)).
- Test overrides: `NFTSET_ROOT`, `GEO_LOADER`, `BLOCKLIST_LOADER`,
  `NFTSET_CHUNK`.

Fails open: a fault keeps the old rules or deletes the table. An empty
allow list would drop every visitor.

Guide: [7. make deploy](../../../docs/guide/07-deploy.md),
[22. Run your server](../../../docs/guide/22-run-your-server.md).
