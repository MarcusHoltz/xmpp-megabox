# services/coturn

TURN server for voice and video calls. Container `coturn` (image
`coturn/coturn`, profile `calls`). This whole folder is mounted at
`/coturn`.

| File | What it does |
|---|---|
| `run.sh` | Entrypoint. Waits for the certificate and the TURN secret, starts `turnserver` with the values below, reloads it (SIGUSR2) when the certificate changes |
| `turnserver.conf` | Ports 3478 (STUN/TURN) and 5349 (TLS), relay range 49152-65535, shared-secret auth, no relay to private or reserved addresses |

Values `run.sh` reads (environment from [`compose.yaml`](../../compose.yaml)):

| Value | From |
|---|---|
| `DOMAIN` | `.env`; becomes the TURN realm |
| `SERVER_IP` | `.env`; the public address (`--external-ip`) |
| `TURN_PRIVATE_IP` | set by `make up` ([`Makefile`](../../Makefile)) |
| `/turn-secret/secret` | `data/turn-secret`, made by `make up`, shared with Prosody |
| `/turn-certs/cert.pem`, `key.pem` | `data/turn-certs`, written by [`prosody/cert-hook.sh`](../prosody/cert-hook.sh) |

- The relay range matches the Oracle firewall in
  [`deploy/main.tf`](../../deploy/main.tf).
- Guide: [12. Voice and video calls](../../docs/guide/12-calls.md).
