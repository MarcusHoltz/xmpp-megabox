# services/edge

nginx on port 443, container `edge` (image `nginx`). Splits port 443 by
TLS name and ALPN: chat (XMPP over 443), web chat, uploads, TURN over TLS,
signup, the front page. Mounts in [`compose.yaml`](../../compose.yaml).

| File | Mounted at | What it does |
|---|---|---|
| `nginx.conf.template` | `/etc/nginx/templates/` | The nginx config. The image fills in `${...}` at start (only the names in `NGINX_ENVSUBST_FILTER`) |
| `15-upload.envsh` | `/docker-entrypoint.d/` | Sets `UPLOAD_MAX_BYTES` from `UPLOAD_MAX_MB` |
| `16-obs.envsh` | `/docker-entrypoint.d/` | Sets `EDGE_HTTP_LOG` and `EDGE_STREAM_LOG`: access logs on for `OBSERVABILITY=slim` or `full`, else off |
| `40-cert-watch.sh` | `/docker-entrypoint.d/` | Copies the Let's Encrypt certificate from `data/lego` to `/run/edge/` (a 1-day self-signed one until it exists) and reloads nginx when it or the country list changes |
| `index.html.j2` | not mounted | Front page template. `make deploy` renders it to `www/index.html` ([`deploy/ansible/site.yml`](../../deploy/ansible/site.yml), `page_*` values) |
| [`www/`](www/) | `/etc/nginx/www` | Front page (generated) and the web chat theme |
| [`anubis-img/`](anubis-img/) | `/etc/nginx/anubis-img` | Images for the Anubis challenge page |

Values in the template:

| Name | From |
|---|---|
| `DOMAIN` | `.env` |
| `UPLOAD_MAX_BYTES` | `15-upload.envsh` |
| `TURN_PRIVATE_IP` | `make up` |
| `EDGE_HTTP_LOG`, `EDGE_STREAM_LOG` | `16-obs.envsh` |

- Country filter: `/var/lib/xmpp-geo/current` from the host, written by
  [`deploy/ansible/files/`](../../deploy/ansible/files/).
- Log format is parsed by [`fluent-bit/parsers.conf`](../fluent-bit/parsers.conf).
- Guide: [13. Any network: port 443](../../docs/guide/13-any-network.md).
