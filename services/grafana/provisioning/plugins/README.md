# services/grafana/provisioning/plugins

Empty. The folder exists because Grafana logs an error at every start
when `provisioning/plugins` is missing.

`.gitkeep` keeps it in git. Plugins themselves are installed by
`GF_PLUGINS_PREINSTALL_SYNC` in
[`compose.yaml`](../../../../compose.yaml), not from here.
