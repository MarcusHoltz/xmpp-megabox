# services/prosody

The chat server. One image, `xmpp-megabox/prosody:local`, runs two
containers from [`compose.yaml`](../../compose.yaml): `prosody` (chat)
and `certs` (Let's Encrypt renewal with lego).

| File | What it does |
|---|---|
| `Dockerfile` | Debian trixie, Prosody from `packages.prosody.im`, the community modules it links from prosody-modules, the modules in [`modules/`](modules/), Converse.js (web chat), lego |
| `prosody.sources` | apt source and signing key for `packages.prosody.im` |
| `prosody.cfg.lua` | Prosody config, mounted at `/etc/prosody/prosody.cfg.lua` in both containers |
| `renew.sh` | `certs` entrypoint. `renew.sh once` (used by `make certs`) or `renew.sh loop` (every 12 h). Picks the names to certify from `DOMAIN`, `SIGNUP`, `CERT_PROFILES`; `CERTS=dns:<provider>` switches to a DNS challenge |
| `cert-hook.sh` | Run by `renew.sh` after each certificate: imports it into Prosody, copies it to `data/turn-certs` for [`coturn`](../coturn/), reloads Prosody |
| [`modules/`](modules/) | Modules written for this stack |

`.env` values `prosody.cfg.lua` reads (Prosody sees `X` as `ENV_X`):
`DOMAIN`, `ADMIN_EMAIL`, `ADMINS`, `SERVER_IP`, `SIGNUP`,
`USER_INVITES`, `FEDERATION`, `RETENTION`, `OBSERVABILITY`,
`UPLOAD_MAX_MB`, `UPLOAD_TOTAL_GB`, `PROFILES`, `BRIDGES`.
Defaults and meaning: [`.env.example`](../../.env.example).

Files it reads from `data/`:

- `turn-secret/secret`: shared with [`coturn`](../coturn/).
- `bridge-secrets/<bridge>/secret`: component passwords, shared with
  each bridge container.

Other links:

- `make up` passes `CONFIG_SHA256` (hash of `prosody.cfg.lua`) so a
  config change restarts Prosody.
- The web chat loads [`edge/www/theme/site.css`](../edge/www/theme/).
- Log lines are parsed by [`fluent-bit`](../fluent-bit/) (`prosody_line`,
  `prosody_auth`).
