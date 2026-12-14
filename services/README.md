# services

One folder per container in [`compose.yaml`](../compose.yaml): its
config and, if the image is built here, its Dockerfile. Files are
mounted read-only; `.env` values reach them as environment variables.

| Folder | Container(s) | Profile |
|---|---|---|
| [`prosody/`](prosody/) | `prosody`, `certs` (chat server, certificate renewal) | always |
| [`edge/`](edge/) | `edge` (nginx on port 443, front page) | always |
| [`anubis/`](anubis/) | `anubis` (front page bot check) | always |
| [`coturn/`](coturn/) | `coturn` (calls, TURN) | `calls` |
| [`signup/`](signup/) | `authentik-server`, `authentik-worker` (signup page) | `signup` |
| [`tor/`](tor/) | `tor` (onion address) | `tor` |
| [`biboumi/`](biboumi/) | `bridge-irc` (IRC bridge) | `bridges` |
| [`matterbridge/`](matterbridge/) | `bridge-matterbridge` (mirrored room) | `bridges` |
| [`fluent-bit/`](fluent-bit/) | `fluent-bit` (log shipping) | `full` |
| [`victoriametrics/`](victoriametrics/) | `victoriametrics` (metrics) | `full` |
| [`grafana/`](grafana/) | `grafana` (dashboards) | `full` |

Containers without a folder here (Movim, slidge bridges, i2pd,
VictoriaLogs, ...) are configured inline in `compose.yaml`.
`make up` (part of `make deploy`) starts each container when `.env`
asks for it: `PROFILES`, `SIGNUP=gated`, `BRIDGES`, `OBSERVABILITY=full`.
Every key: [`.env.example`](../.env.example).
