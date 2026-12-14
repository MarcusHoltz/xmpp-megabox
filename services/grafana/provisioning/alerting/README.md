# services/grafana/provisioning/alerting

Empty: the stack ships no alert rules. The folder exists because Grafana
logs an error at every start when `provisioning/alerting` is missing.

`.gitkeep` keeps it in git. To add rules, put Grafana alerting
provisioning files (`.yaml`) here.
