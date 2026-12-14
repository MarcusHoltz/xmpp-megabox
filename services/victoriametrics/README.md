# services/victoriametrics

Metrics store, container `victoriametrics` (profile `full`, on with
`OBSERVABILITY=full`).

| File | Mounted at | What it does |
|---|---|---|
| `scrape.yml` | `/etc/victoriametrics/scrape.yml` | Scrape targets, every 30 s, Prometheus syntax |

Targets (compose service names, none published on the host):

| Job | Target |
|---|---|
| `victoriametrics` | itself, `localhost:8428` |
| `victorialogs` | `victorialogs:9428` |
| `fluent-bit` | `fluent-bit:2020` ([`fluent-bit/`](../fluent-bit/)) |
| `prosody` | `prosody:5280`, mod_http_openmetrics |

- `make up` passes the file's hash (`SCRAPE_SHA256`) so a change
  restarts the container.
- Grafana reads it as datasource `VictoriaMetrics`
  ([`grafana/provisioning/datasources/`](../grafana/provisioning/datasources/)).
- Guide: [16. Logs](../../docs/guide/16-logs.md).
