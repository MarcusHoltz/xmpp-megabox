# services/grafana/provisioning/dashboards

Dashboards, loaded into Grafana folder `xmpp-megabox` by
`dashboards.yaml` (one file provider, every `.json` here).

| File | Dashboard | Data | Shows |
|---|---|---|---|
| `xmpp-health.json` | XMPP server health | VictoriaMetrics | Prosody's own counters (mod_http_openmetrics) |
| `xmpp-logins.json` | XMPP logins | VictoriaLogs | Failed XMPP logins (Prosody mod_log_auth), by country and network |
| `edge-connections.json` | Edge connections | VictoriaLogs | Every TLS connection on port 443, by route: web, xmpp-client, xmpp-server, turns, acme |
| `web-traffic.json` | Web traffic | VictoriaLogs | Every HTTP request `edge` answered |
| `bots.json` | Bots and scanners | VictoriaLogs | 404 probes and what Anubis let through |
| `server-events.json` | Server events | VictoriaLogs | Errors and warnings from every program and container |
| `server-logins.json` | Server logins | VictoriaLogs | SSH logins and sudo commands |
| `server-explorer.json` | Server explorer | VictoriaLogs | Search the journal by service, priority and words |
| `pipeline.json` | Pipeline | VictoriaMetrics | Health of the log and metrics pipeline: sources up, lines dropped, buffer and disk use |

- Data source uids `victorialogs` and `victoriametrics` are defined in
  [`../datasources/datasources.yaml`](../datasources/datasources.yaml).
- Log fields (`service`, `area`, `kind`, `route`, `geo_*`, ...) come
  from [`services/fluent-bit/`](../../../fluent-bit/).
- Each dashboard's `description` has the full detail.
