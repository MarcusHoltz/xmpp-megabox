# services/grafana/provisioning

Grafana reads this folder at every start (`/etc/grafana/provisioning`).

| Folder | What it holds |
|---|---|
| [`datasources/`](datasources/) | VictoriaLogs and VictoriaMetrics |
| [`dashboards/`](dashboards/) | The dashboard JSON files and the provider that loads them |
| [`alerting/`](alerting/) | Empty (no alert rules) |
| [`plugins/`](plugins/) | Empty (plugins come from `compose.yaml`) |

`alerting/` and `plugins/` exist only because Grafana logs an error at
start when they are missing.
