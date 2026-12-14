---
title: Mattermost
description: Mattermost direct channels and private channels in your XMPP app, through matteridge.
type: how-to
---

# Mattermost

Starts from: `mattermost` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `mattermost` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: matteridge (slidge), at `mattermost.chat.example.com`.

## What you need first

- A Mattermost account and its server's address (for example
  `https://mattermost.example.org`).
- Your session token: matteridge asks for the `MMAUTH_TOKEN` cookie
  ("Get your MMAUTH_TOKEN on the web interface, using the dev tools of
  your browser (it's a cookie)", its sign-up form). Log in to Mattermost
  in a web browser, open the developer tools (F12), then Storage (Firefox)
  or Application (Chrome), Cookies, your Mattermost site, and copy the
  value of `MMAUTH_TOKEN`.

## Steps

1. Register with `mattermost.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** a form with Mattermost server URL, MMAUTH_TOKEN, Base
      path (`/api/v4`), Websocket base path (`/websocket`) and Strict SSL
      verification.
2. Fill in the server address and the token; leave the rest.
    - **Expect:** the form closes without an error.
3. Send a message to `name@mattermost.chat.example.com` (`name`
   is the person's Mattermost user name).
    - **Expect:** it arrives in their direct channel; their answer comes
      back to you.
4. Join a private channel or group message from the invitation
   the gateway sends you.
    - **Expect:** a group chat with that channel's members.

## How it looks

- Direct channels are 1:1 chats with `name@mattermost.chat.example.com`.
- Private channels and group messages are group chats, address
  `<channel id>@mattermost.chat.example.com`.
- What you post from another Mattermost app shows up in your XMPP apps
  as sent by you.

## Check

Messages go both ways in a direct channel (step 3) and in a group chat
(step 4).

## Gotchas

- Join a new channel from the gateway's invitation. A join sent while
  the gateway is still setting the channel up (right after you were
  added) gets no answer until the gateway restarts (a slidge bug, fixed
  upstream but not in matteridge's release). An app that joins on
  its own from the new bookmark could hit the same.

Back to [21. Bridges](../21-bridges.md).
