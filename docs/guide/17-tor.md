---
title: Tor
description: A Tor (onion) address that leads to the same server and the same accounts.
type: how-to
---

# 17. Tor

Starts from: `make deploy` ends without an error (chapter 7).
Time: about 5 minutes.
Cost: nothing.

Covers: a Tor address (an onion) for your server, so people on networks
that block it, or who want to hide where they connect from, reach the
same server with the same account.

![Domain, Tor and I2P: what works each way in](../assets/diagrams/tor-i2p-ways-in.svg)

## What you get

- An address like `abcdefgh...uvwxyd.onion` (56 letters and digits)
  that leads to your server's chat ports (5222, 5223, 5269) through Tor.
  Addresses stay `you@chat.example.com`; only the app's connection
  goes to the onion.
- The app checks the server's certificate against your domain, as
  always. There is no second certificate and no second account.
- Files, blogs and the web chat stay at their normal names
  (`upload.`, `social.`, `/web`). An app or browser that sends
  everything through Tor reaches them through Tor too, but not at the
  onion: browsers would check the certificate against the onion's name
  and refuse it.
- No login code for the onion itself: anyone with the address can
  reach the login, as on your domain.
- The onion is reachable from anywhere, also with `GEO_COUNTRIES` set
  (chapter 7): the country filter does not see Tor users.
- Every login over the onion counts as one address for the
  wrong-password limit (chapter 7): one person guessing over Tor
  delays every Tor login while it lasts.

## Steps

1. Add `tor` to `PROFILES` in `.env` (all profiles listed, for
   example `PROFILES=calls,web,social,tor`), then run `make deploy`.
    - **Expect:** a line `up: onion <address>.onion`. The first start
      takes about a minute longer.
    - The address is also in the output of every later `make deploy`.
    - The front page shows the onion address in its Anonymity section:
      `make deploy` renders the page, then the `page` step fills in the
      onion after the containers start.
2. Give the address to people who use Tor. In their app: server
   or host name = the onion address, port 5222, and the app's
   connection sent through Tor (on Android: Orbot).
    - **Expect:** they log in as `you@chat.example.com`.

## Does not work

- Talking to servers that exist only on Tor (their address is an
  onion). The Prosody module for that (mod_onions) loses messages on
  Prosody 13, so it is not used. Servers with a
  normal domain are reached as always.
- Calls over Tor are not known to work. Tor carries only TCP, so a
  call would go through your relay over TCP.

## Keep the address

- The address comes from a key in `data/tor-data` on the server.
  A new key is a new address, and everyone has to change their app.
  `make backup` keeps it (chapter 18).
- `make deploy` and restarts keep the key.

## Check

An app sent through Tor (step 2) logs in at the onion and sends a
message to another account.

## Gotchas

- Tor finds Prosody by a fixed address on a small Docker network of
  its own: Tor reads that address once, at start.

Next: [18. Backups and updates](18-backups.md).
