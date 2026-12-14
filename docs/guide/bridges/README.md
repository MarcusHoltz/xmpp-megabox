# docs/guide/bridges

One page per bridged network. Read
[`../21-bridges.md`](../21-bridges.md) first: it turns bridges on
(`PROFILES` has `bridges`, `BRIDGES` lists the networks in `.env`).

| File | Network | Runs as |
|---|---|---|
| [`signal.md`](signal.md) | Signal | slidge gateway, `bridge-signal` |
| [`whatsapp.md`](whatsapp.md) | WhatsApp | slidge gateway, `bridge-whatsapp` |
| [`telegram.md`](telegram.md) | Telegram | slidge gateway, `bridge-telegram` |
| [`discord.md`](discord.md) | Discord | slidge gateway, `bridge-discord` |
| [`matrix.md`](matrix.md) | Matrix | slidge gateway, `bridge-matrix` |
| [`mattermost.md`](mattermost.md) | Mattermost | slidge gateway, `bridge-mattermost` |
| [`steam.md`](steam.md) | Steam | slidge gateway, `bridge-steam` |
| [`irc.md`](irc.md) | IRC | biboumi, `bridge-irc` ([`services/biboumi/`](../../../services/biboumi/)) |
| [`mirror.md`](mirror.md) | Mirrored room (XMPP room linked to other chats) | matterbridge, `bridge-matterbridge` ([`services/matterbridge/`](../../../services/matterbridge/)) |
| [`sms.md`](sms.md) | SMS | JMP, an outside service; no container here |
