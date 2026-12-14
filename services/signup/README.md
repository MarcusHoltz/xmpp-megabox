# services/signup

Signup page for `SIGNUP=gated`: an Authentik flow at `join.DOMAIN`.
Mounted at `/blueprints/custom` in `authentik-worker` (profile `signup`).

| File | What it does |
|---|---|
| `signup.yaml` | Authentik blueprint: flow `signup` with CAPTCHA (Cloudflare Turnstile), email prompt and check that it is unused, username from the email, email verification, TOTP, then an XMPP invite and redirect |

- Not auto-applied (label `instantiate: "false"`). `make up` runs
  `ak apply_blueprint custom/signup.yaml` after each start
  ([`Makefile`](../../Makefile)).
- `.env` values it reads: `DOMAIN`, `TURNSTILE_SITEKEY`,
  `TURNSTILE_SECRET`.
- The invite step calls Prosody's invites API with the key in
  `data/signup-secrets/invites_api_key`, made by `make up`.
- `edge` routes `join.DOMAIN` to Authentik
  ([`edge/nginx.conf.template`](../edge/nginx.conf.template)).
- Guide: [11. Invites](../../docs/guide/11-invites.md).
