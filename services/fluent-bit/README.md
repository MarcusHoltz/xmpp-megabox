# services/fluent-bit

Log shipper, container `fluent-bit` (profile `full`, on with
`OBSERVABILITY=full`). Reads the host journal (Docker writes every
container's lines there) and sends it to VictoriaLogs. Files are
mounted in `/fluent-bit/etc/`.

| File | What it does |
|---|---|
| `fluent-bit.conf` | Pipeline: journal input, the filters below, HTTP output to `victorialogs:9428` |
| `obs.lua` | Lua filters called by `fluent-bit.conf`. `classify`: sets `service` (compose service name or program name) and `area`. `kinds`: sets `kind` and `route_kind` |
| `parsers.conf` | Regexes: `edge_http`, `edge_stream`, `edge_anubis`, `http_request` for nginx lines; `prosody_line`, `prosody_auth` for Prosody lines |

Values:

- `PROJECT` (compose project name, from `compose.yaml`): `obs.lua`
  strips it from container names.
- `data/fluent-bit`: journal cursor and disk buffer (cap 512M).
- `data/geoip`: DB-IP Lite databases for country and network fields,
  downloaded by `make geoip`.
- Port 2020: its own metrics, scraped by
  [`victoriametrics/scrape.yml`](../victoriametrics/scrape.yml).

The nginx log formats must match
[`edge/nginx.conf.template`](../edge/nginx.conf.template). The fields
feed the dashboards in [`grafana/`](../grafana/). Guide:
[16. Logs](../../docs/guide/16-logs.md).
