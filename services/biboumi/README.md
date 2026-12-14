# services/biboumi

Image for the IRC bridge, container `bridge-irc` (profile `bridges`,
on when `BRIDGES` in `.env` has `irc`).

| File | What it does |
|---|---|
| `Dockerfile` | Debian trixie with the `biboumi` package; image `xmpp-megabox/biboumi:local` |

- Config file `/etc/biboumi/biboumi.cfg` comes from `configs.biboumi`
  in [`compose.yaml`](../../compose.yaml): host `irc.${DOMAIN}`, Prosody
  component port 5347.
- Component password: `data/bridge-secrets/irc/secret`, made by
  `make up`, read by Prosody too
  ([`prosody/prosody.cfg.lua`](../prosody/prosody.cfg.lua)).
- Guide: [IRC](../../docs/guide/bridges/irc.md).
