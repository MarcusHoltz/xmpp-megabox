---
title: WhatsApp
description: Your WhatsApp chats in your XMPP app, through slidge-whatsapp as a linked device.
type: how-to
---

# WhatsApp

Starts from: `whatsapp` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `whatsapp` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: slidge-whatsapp (slidge), at
`whatsapp.chat.example.com`. It joins your WhatsApp account as a linked
device.

## Before you start

Its docs warn: "WhatsApp is actively fighting alternative clients such
as slidge-whatsapp." They advise turning on extra security on the
WhatsApp account (2FA) and making "normal" traffic on
the account from the server's IP address (for example WhatsApp Web in a
browser that goes through the server by an SSH SOCKS proxy). WhatsApp
may lock an account it catches; the risk is yours.

## Steps

1. Register with `whatsapp.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** "Continue and scan the resulting QR codes on your main
      device, or alternatively, use the 'pair-phone' command".
2. Continue; in WhatsApp on your phone, open Linked devices and
   scan the QR code the gateway sends.
    - **Expect:** your WhatsApp chats appear in your app.

## Check

Your WhatsApp chats appear in your app (step 2).

Back to [21. Bridges](../21-bridges.md).
