---
title: Voice and video calls
description: The call relay the server runs, its ports, which apps call, and how to turn calls off.
type: how-to
---

# 12. Voice and video calls

Starts from: `make deploy` ends without an error (chapter 11).
Time: nothing to do unless you turn calls off (one `make deploy`, about
3 minutes).
Cost: nothing.

Covers: what the server runs for calls, the ports, which apps call,
turning calls off.

## What the server runs

A call goes straight between the two phones when it can. When a network
blocks that (mobile data, office and hotel Wi-Fi often do), it goes
through a relay on your server: TURN (Traversal Using Relays around NAT,
a server that forwards the call's audio and video). The call stays
end-to-end encrypted; the relay only forwards it.

- `make deploy` runs coturn (the TURN server) next to Prosody. Prosody
  gives each logged-in app a TURN login that is valid for one day, so
  only your users can use the relay.
- Ports: 3478 (UDP and TCP), 5349 (TCP, TLS with your Let's Encrypt
  certificate), and UDP 49152-65535 for the relayed audio and video.
  Chapter 7 opened them.
- On networks that allow only web traffic, apps can reach the relay at
  `turns.chat.example.com` on port 443 (the `turns.` record from
  chapter 7). The front door on 443 sends that name to the relay's TLS
  port.
- A friend on another server uses their own server's relay.
- The relay does not forward to private addresses (your server's own
  services, Oracle's internal ones), except the server's own address,
  which two callers on your server need to reach each other. Only UDP
  is relayed; on that address the only UDP service is the DHCP client
  (port 68). `make deploy` turns off LLMNR (a
  local-network name lookup on port 5355 that told the server's name).
- The certificate renews on its own: coturn picks up the new one within
  a minute, without a restart.

## Apps that call

Audio and video calls between two people:

| App | Calls |
|---|---|
| Conversations (Android) | yes |
| Monal (iPhone, iPad, Mac) | yes |
| Dino (Linux) | yes |
| Gajim (desktop) | no (turned off since Gajim 2.0.0) |
| Movim (browser, chapter 14) | yes |
| Converse.js (browser, chapter 13) | not known |

Start a call from the chat with the person: the phone or camera button
at the top.

## Turn calls off

Calls are on by default. `PROFILES` in `.env` on your computer switches
them: unset means the default; empty turns calls off.

1. Add the line `PROFILES=` to `.env`, then run `make deploy`.
    - **Expect:** no `up: coturn running` line.
    - With calls off, Movim (chapter 14) still makes calls: at the
      start of each one the browser asks Google's servers for its
      public address, so Google sees it (chapter 15).
2. To turn calls on again, remove the `PROFILES=` line, then
   run `make deploy`.
    - **Expect:** `up: coturn running` is back.

## Check

`make deploy` shows `up: coturn running`. A video call between a phone
on mobile data and another device connects, with picture and sound both
ways.

- **If** the call rings but never connects: the relay ports may be
  closed. On Oracle, check that `make oracle` was run after the last
  update (chapter 7). On your own server, check that the provider's
  firewall or your router lets in UDP 3478 and 49152-65535 (chapter
  19). Then run `make deploy` again.

**If** `make deploy` stops after `up: prosody running` with coturn's log:
`run.sh: TURN_PRIVATE_IP empty` means coturn was started by hand
(`docker compose up`) instead of `make up`; run `make deploy` again.

Next: [13. Any network: port 443 and the browser](13-any-network.md).
