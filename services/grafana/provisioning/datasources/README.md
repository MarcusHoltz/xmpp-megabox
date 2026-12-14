# services/grafana/provisioning/datasources

| File | What it does |
|---|---|
| `datasources.yaml` | Two data sources, by compose service name |

| Name | uid | Type | URL |
|---|---|---|---|
| VictoriaLogs (default) | `victorialogs` | `victoriametrics-logs-datasource` plugin | `http://victorialogs:9428` |
| VictoriaMetrics | `victoriametrics` | built-in `prometheus` | `http://victoriametrics:8428` |

- The plugin is installed by `GF_PLUGINS_PREINSTALL_SYNC` in
  [`compose.yaml`](../../../../compose.yaml).
- The uids are referenced by every file in
  [`../dashboards/`](../dashboards/).
- Logs arrive from [`fluent-bit`](../../../fluent-bit/), metrics from
  [`victoriametrics/scrape.yml`](../../../victoriametrics/scrape.yml).
