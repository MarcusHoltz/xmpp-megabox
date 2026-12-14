---
title: Steam
description: Chat with your Steam friends from your XMPP app, through sleamdge.
type: how-to
---

# Steam

Starts from: `steam` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `steam` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: sleamdge (slidge), at `steam.chat.example.com`.

Steam group chats can show without names, and fetching their history
can fail with `Result.AccessDenied`.

## Steps

1. Register with `steam.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** "Enter steam credentials": Steam username and Password.
2. Fill them in and send the form.
    - **Expect:** the gateway asks for a code (two-factor);
      enter it.
      Your Steam friends appear in your app.
3. Open the chat with a Steam friend in your app and send a
   message.
    - **Expect:** it arrives in Steam; their replies arrive in your app.

## What passes (sleamdge's code)

- Text both ways.
- A file sent from XMPP arrives in Steam as a link to the file.
- From Steam, only the text of a message is passed on.
- Reactions both ways.

## Check

Sign-in, in the gateway's log (`docker compose logs bridge-steam`):
`Login success for you@chat.example.com`. A message each way arrives
(step 3).

## Gotchas

After a Prosody restart the gateway can hang instead of exiting. Its
log then repeats `Heartbeat
blocked for more than N seconds` every 10 s. The healthcheck in
`compose.yaml` stops it within 30 s and Docker starts it again; nothing
to do. `docker compose ps bridge-steam` shows `(healthy)` while it is
connected.

Back to [21. Bridges](../21-bridges.md).
