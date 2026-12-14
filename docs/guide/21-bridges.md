---
title: Bridges to other networks
description: Gateways to Signal, WhatsApp, Telegram, Discord, Matrix, Mattermost, Steam, IRC and SMS, and how to register with them.
type: how-to
---

# 21. Bridges to other networks

Starts from: `make deploy` ends without an error (chapter 7).
Time: a few minutes to turn bridges on; each network then takes a few
minutes per person.
Cost: nothing on the server. Some networks need things of their own
(an account, a phone number, an API id); each network's page says what.

Covers: reaching people on Signal, WhatsApp, Telegram, Discord, Matrix,
Mattermost, Steam and IRC from your XMPP account, SMS through JMP,
and one group chat mirrored into rooms on other networks.

A **gateway** (also called a bridge) is a program on your server that
logs in to another network as you and passes messages both ways. Your
contacts on that network show up in your app as addresses like
`alice@signal.chat.example.com`; their groups show up as group chats.

![Bridges: one XMPP account reaches ten networks through gateways on your server](../assets/diagrams/bridges-map.svg)

## Before anyone registers

- **The server sees bridged messages.** slidge's README: a gateway
  breaks end-to-end encryption, "or more precisely one of the 'ends'
  become the gateway itself". Whoever runs the server can read what goes
  through a gateway, and the gateway keeps your login for the other
  network on the server. OMEMO between two XMPP accounts is not
  affected.
- **WhatsApp and Discord fight unofficial apps.** Their gateways' docs
  warn that those networks are "actively fighting alternative clients"
  and may lock an account they catch. The risk is on your own account
  (their pages, below).
- **IRC networks have rules for bridges.** Libera.Chat's FAQ asks an
  XMPP bridge to show the XMPP address in the IRC "real name"; this
  server does that for every user. Libera forbids "double bridging",
  so a mirrored room (below) must not include Libera.
- **Without a domain, bridges are unconfirmed.** Gateways get names
  under your domain (`signal.chat.example.com`); with an IP address
  they become names like `signal.203.0.113.10`.

## Steps

1. In `.env`, add `bridges` to `PROFILES` (all profiles listed,
   for example `PROFILES=calls,web,social,tor,i2p,bridges`).
    - **Expect:** nothing yet; the next step uses it.
2. In `.env`, list the networks you want in `BRIDGES`, for
   example `BRIDGES=matrix,mattermost,irc` (any of `signal`,
   `whatsapp`, `telegram`, `discord`, `matrix`, `mattermost`, `steam`,
   `irc`, `matterbridge`).
    - **Expect:** nothing yet.
    - **If not:** `matterbridge` also needs the file of the mirrored room
      ([Mirrored room](bridges/mirror.md)); leave it out until then.
3. Run `make deploy`.
    - **Expect:** a line `up: bridges running: matrix mattermost irc`
      (your list).
    - **If not:** `make deploy` stops and prints the last 20 lines of
      `bridge-<name>`'s log. A gateway that starts and then keeps
      crashing stops `make deploy` 30 seconds later instead, with
      `up: xmpp-megabox-bridge-<name>-1: restarting` (or `restarted
      ... times`) and its log (chapter 7). More: log in to the server (chapter 8,
      step 1), run
      `cd xmpp-megabox && docker compose logs --tail 30 bridge-<name>`.
4. Follow the page of each network you turned on (below).
    - **Expect:** that page's check.

A network you take out of `BRIDGES` is stopped by the next
`make deploy`; its data stays in `data/bridge-<name>` on the server.

## Networks

| Network | Page | Limits |
|---|---|---|
| Matrix | [Matrix](bridges/matrix.md) | |
| Mattermost | [Mattermost](bridges/mattermost.md) | |
| IRC | [IRC](bridges/irc.md) | |
| Mirrored room | [Mirrored room](bridges/mirror.md) | |
| Signal | [Signal](bridges/signal.md) | files from XMPP to Signal fail |
| WhatsApp | [WhatsApp](bridges/whatsapp.md) | sign-in unconfirmed |
| Telegram | [Telegram](bridges/telegram.md) | |
| Discord | [Discord](bridges/discord.md) | |
| Steam | [Steam](bridges/steam.md) | group chats unconfirmed |
| SMS | [SMS (JMP)](bridges/sms.md) | paid service; unconfirmed |

## Register with a gateway (every slidge network)

The gateways' docs give two ways; both end in the same sign-up form:

- **Gajim, Movim, Cheogram:** the "Register" command on the gateway's
  address (for example `matrix.chat.example.com`, no `@`).
- **Conversations:** send a chat message `register` to the gateway's
  address.

The gateway's address is not an account. Sign in to your own XMPP
account first, then register with the gateway from it:

- Entered as a server in Gajim's "Add Account", the gateway's address
  fails with `host-unknown`: it reaches your server, which answers
  "This server does not serve telegram.chat.example.com".
- In Gajim: the account's menu, "Discover Services…", select the
  gateway, the "Command" button, then "Register". The "Register" button
  in that window sends the older sign-up request (XEP-0077), which the
  gateway refuses: "You must use adhoc commands to register to this
  gateway."
- Gajim speaks OMEMO 1 only, so it cannot chat encrypted with an
  OMEMO 2-only app such as [Kaidan](https://www.kaidan.im). Keep it for Discover Services
  anyway, and keep your contacts on OMEMO 1:
  [OMEMO 1 and OMEMO 2](omemo.md).
- **Expect:** the gateway's chat says "Thank you for registering. Type
  'help' to list the available commands".

To stop, use the gateway's "Unregister" command (or `unregister` as a
chat message) **before** you delete your XMPP account: a deleted
account's registration stays, and the gateway goes on logging in to the
other network for it.

## Updates and backups

- WUD (chapter 18) moves every gateway except IRC to its newest image
  on its own: `latest` for Telegram, Discord, Matrix, Mattermost,
  Steam and the mirrored room; `latest-arm64` or `latest-amd64`
  (picked by `make deploy` for your server) for Signal and WhatsApp.
  The IRC gateway is built on the server; `make deploy` rebuilds it
  with the newest Debian package.
- `make backup` (chapter 18) keeps every gateway's folder: your
  sign-ins, contacts and the gateways' secrets. The mirrored room's
  `matterbridge.toml` is next to `.env` on your computer: keep a copy
  with `.env`.

## Check

- `make deploy` shows `up: bridges running:` with every network in
  `BRIDGES` (step 3).
- Each network's page check passes (step 4).

## Gotchas

- Right after Prosody restarts it refuses gateways for up to about 30
  seconds; they connect again on their own.

Next: [16. Logs](16-logs.md).
