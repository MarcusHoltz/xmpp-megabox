# mod_auth_throttle

Per-IP limit on failed logins. Enabled in every setup
(`modules_enabled` in [`prosody.cfg.lua`](../../prosody.cfg.lua)).

| File | What it does |
|---|---|
| `mod_auth_throttle.lua` | Counts failed logins per IP address (Prosody `util.throttle`, 5 per 30 s). Over the limit, the next login attempt from that address gets `temporary-auth-failure` before the password is checked. Covers SASL and SASL2. Addresses idle for 24 h are forgotten (hourly) |

- No options. The numbers are in the code: `new_throttle(5, 30)` and
  `86400`.
- Logs `Too many failed logins from <ip>` at `warn`.
- Prosody's own failed-login lines feed the XMPP logins dashboard
  ([`grafana`](../../../grafana/provisioning/dashboards/)).
