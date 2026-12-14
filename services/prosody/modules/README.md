# services/prosody/modules

Prosody modules written for this stack. The
[`Dockerfile`](../Dockerfile) copies each folder to
`/usr/local/lib/prosody-modules/` (the `plugin_paths` in
[`prosody.cfg.lua`](../prosody.cfg.lua)). Prosody loads `mod_<name>.lua`
from each.

| Folder | Enabled | What it does |
|---|---|---|
| [`mod_auth_throttle/`](mod_auth_throttle/) | always | Slows password guessing: per address, after failed logins, refuses further tries for a while |
| [`mod_circles/`](mod_circles/) | always | Circles: groups whose members are each other's contacts and share one chat. `prosodyctl shell circle ...` commands |
| [`mod_signup_closed/`](mod_signup_closed/) | `SIGNUP=closed` | Refuses every new account |
| [`mod_signups/`](mod_signups/) | `SIGNUP=open`, `gated` | Self-signups get role `signup` and join the admin-owned chat `signups@conference.DOMAIN` |
