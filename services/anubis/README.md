# services/anubis

Bot check in front of the front page. Container `anubis`
(image `ghcr.io/techarohq/anubis`), config in
[`compose.yaml`](../../compose.yaml).

| File | Mounted at | What it does |
|---|---|---|
| `botPolicy.yaml` | `/policy/botPolicy.yaml` | Denies known bad clients (Anubis's bundled lists), then a proof-of-work challenge (`hashx`, difficulty 18) for every other request. No allow rules: crawlers and scripts get the same check |

- `edge` sends `/` and `/.within.website/` to Anubis
  ([`edge/nginx.conf.template`](../edge/nginx.conf.template)); Anubis
  serves the page from `edge` port 8081 (`services/edge/www/`) after the
  check passes.
- Challenge page images: [`edge/anubis-img/`](../edge/anubis-img/).
- Anubis log lines feed the Bots dashboard
  ([`grafana/`](../grafana/), `OBSERVABILITY=full`).
