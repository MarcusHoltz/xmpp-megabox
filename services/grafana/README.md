# services/grafana

Dashboards, container `grafana` (profile `full`, on with
`OBSERVABILITY=full`). Listens on `127.0.0.1:3000` of the server only;
reach it through an SSH tunnel. Admin password:
`data/grafana-secret/admin_pass`.

| Folder | What it holds |
|---|---|
| [`provisioning/`](provisioning/) | Mounted at `/etc/grafana/provisioning`: data sources and dashboards loaded at start |

Plugins are installed at start by `GF_PLUGINS_PREINSTALL_SYNC` in
[`compose.yaml`](../../compose.yaml). Guide:
[16. Logs](../../docs/guide/16-logs.md).
