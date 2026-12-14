---
title: IRC
description: Join IRC channels and chat with IRC users from your XMPP account, through biboumi.
type: how-to
---

# IRC

Starts from: `irc` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `irc` (chapter 21).
Time: a minute per channel.
Cost: nothing.

Gateway: biboumi (Debian package), at
`irc.chat.example.com`. No sign-up: each person gets their own
connection to each IRC server they use.

## Steps

1. Join the group chat `#channel%irc.example.net@irc.chat.example.com`
   (the channel, `%`, the IRC server's name), with the nick you want.
    - **Expect:** you are in the channel; people there see your nick
      join.
    - **If not:** no answer: the IRC server may have a certificate your
      server does not trust (see Gotchas).
2. Send a message in the group chat.
    - **Expect:** it shows in the IRC channel; their messages come back.
3. For a private message, chat with
   `nick%irc.example.net@irc.chat.example.com`.
    - **Expect:** a 1:1 chat with that IRC user.

## What others see

- Your IRC "real name" (in `WHOIS`) is your XMPP address, for example
  `alice@chat.example.com`, and you cannot change it. Libera.Chat's FAQ
  asks bridges to show it; this server does so for every network.

## Check

Messages go both ways in the channel (step 2) and in a 1:1 chat
(step 3).

## Gotchas

- biboumi tries TLS first (port 6697) and does not fall back to a plain
  connection when the certificate check fails. For a server with a
  self-signed certificate, run the "Configure a few settings for that
  IRC server" command on `irc.example.net@irc.chat.example.com` and set
  "Verify certificate" off (biboumi user docs). Send the form back with
  every field as shown: a field left empty is saved empty, and without
  ports biboumi does not connect.

Back to [21. Bridges](../21-bridges.md).
