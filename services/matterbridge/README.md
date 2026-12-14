# services/matterbridge

Example config for the mirrored room bridge, container
`bridge-matterbridge` (on when `BRIDGES` in `.env` has `matterbridge`).

| File | What it does |
|---|---|
| `matterbridge.toml.example` | Links one XMPP room with an IRC channel and a Matrix room (gateway `mirror`). Every server, account and room in it is a placeholder |

Use:

```bash
cp services/matterbridge/matterbridge.toml.example matterbridge.toml
```

- `matterbridge.toml` sits next to `.env`, is in `.gitignore` (it holds
  passwords and tokens), and is mounted read-only by
  [`compose.yaml`](../../compose.yaml).
- `make up` stops if `BRIDGES` has `matterbridge` and the file is
  missing ([`Makefile`](../../Makefile)).
- Keep a copy with `.env`.
- Guide: [Mirrored room](../../docs/guide/bridges/mirror.md).
