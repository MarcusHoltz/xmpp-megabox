---
title: Mirrored room
description: One group chat mirrored into rooms on IRC, Matrix and other networks by a relay bot.
type: how-to
---

# Mirrored room

Starts from: `make deploy` ends without an error with `bridges` in
`PROFILES` (chapter 21).
Time: about 15 minutes.
Cost: nothing.

One group chat on your server, mirrored into a room on each other
network you name: what anyone writes in one shows up in all of them,
and nobody there has to sign up for anything. A relay bot (the
matterbridge community fork) sits in every room and repeats each
message, with the sender's name in front: `[irc] <bob> hello`.

## What you need first

- An account for the bot on each other network (for example a Matrix
  account and an IRC nick), and the rooms there.
- Not Libera.Chat: its rules forbid "double bridging, including over
  XMPP".

## Steps

1. On the server, make the bot's XMPP account (chapter 8, step
   2, with a name like `mirror@chat.example.com`).
    - **Expect:** `OK`.
2. On your computer, in the repo folder, start from the example
   file:

    ```
    cp services/matterbridge/matterbridge.toml.example matterbridge.toml
    ```

    - **Expect:** a new `matterbridge.toml` next to `.env`. It is never
      committed (`.gitignore`): it holds the bot's passwords.
3. Edit `matterbridge.toml`: under `[xmpp.a]` set
   `Server="chat.example.com:5222"`, `Jid`, `Password`,
   `Muc="conference.chat.example.com"`; set each other network's account
   (settings per network: the fork's `docs/protocols/<network>/`),
   replacing the example's `Server=` lines with the real servers; under
   `[[gateway.inout]]` name the room on each network. Delete the
   account and the `[[gateway.inout]]` of a network you do not use.
    - **Expect:** one `[[gateway.inout]]` per room.
4. Add `matterbridge` to `BRIDGES` in `.env`, then run
   `make deploy`.
    - **Expect:** `up: bridges running: ... matterbridge`.
    - **If not:** `matterbridge.toml next to .env is missing`: step 2.
5. Write a message in the group chat.
    - **Expect:** it shows in each other room with the bot's prefix.

## Check

A message in any one of the rooms shows up in all the others
(step 5).

## Gotchas

- The bot writes its Matrix access token into its log in plain text
  (`docker compose logs bridge-matterbridge`). Treat the server's logs
  like the passwords.
- If a Matrix room named in the file does not exist, the bot stops at
  start.
- `make backup` does not hold `matterbridge.toml`: keep a copy with
  `.env`.

Back to [21. Bridges](../21-bridges.md).
