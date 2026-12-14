---
title: Telegram
description: Your Telegram chats and groups in your XMPP app, through slidgram.
type: how-to
---

# Telegram

Starts from: `telegram` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `telegram` (chapter 21).
Time: about 10 minutes.
Cost: nothing.

Gateway: slidgram (slidge), at `telegram.chat.example.com`.

Every chat of the Telegram account you sign in with appears on your
server: whoever runs the server can read them.

## What you need first

- A Telegram account made in an official Telegram app (the sign-up
  form: "You need to create a telegram account in an official telegram
  client").
- An API ID and API Hash from https://my.telegram.org/apps . This server
  sets none, so each person enters their own when they register
  (slidgram's settings: "If you dont set it, users will have to enter
  their own on registration").

## Steps

1. Register with `telegram.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** a form with Phone number, Password (only if you set one
      in Telegram), API ID and API Hash.
2. Fill it in and send it.
    - **Expect:** a confirmation code arrives in your official Telegram
      app; the gateway asks for it.
3. Enter the code.
    - **Expect:** "Thank you for registering"; your Telegram groups
      appear in the gateway's "Groups" command, "List your legacy
      groups".
4. Look at the gateway's status in your app.
    - **Expect:** "Syncing groups…", then "Connected as" and your
      Telegram name.
    - **If** it stays at "Syncing groups…" (every group answers "Legacy
      session is not fully initialized, retry later", a group made after
      sign-in is missing): on the server, `docker compose restart
      bridge-telegram`. The next sync finishes.

What appears in your app:

- Every 1:1 Telegram chat, as
  `<Telegram user ID>@telegram.chat.example.com`.
  That includes Telegram's own bots you talk to, such as BotFather
  (`93372553@telegram.chat.example.com`).
- Every group, as `group<chat ID>@telegram.chat.example.com`, in the
  gateway's "Groups" command. Small groups go into your bookmarks
  with autojoin on; supergroups and channels with autojoin off ("Not
  auto-joining" in the gateway's log).

Only a Telegram user account signs in here. A bot token does not:
slidgram treats bots as contacts.

## Check

Sign-in, in the gateway's log (`docker compose logs bridge-telegram`):

```
INFO:slidge.core.gateway:Login success for you@chat.example.com
```

Messages and files go both ways, 1:1 and in groups. A message sent
from the official Telegram app in a group also appears in the group on
XMPP.

Back to [21. Bridges](../21-bridges.md).
