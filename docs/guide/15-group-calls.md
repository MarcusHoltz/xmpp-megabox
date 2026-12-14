---
title: Group calls
description: Calls with 3 to 5 people in Movim, which apps make them, and people on other servers.
type: explanation
---

# 15. Group calls

Starts from: `make deploy` ends without an error (chapter 14).
Time: nothing to do.
Cost: nothing.

Covers: calls with 3 to 5 people, which apps make them, people on other
servers.

## What you get

- **Group calls in Movim** (chapter 14), in a private group (chapter
  10: members-only, members see each other's addresses). Movim offers
  no call in other groups.
- Everyone in the call sends audio and video to everyone else, straight
  or through your relay (chapter 12). In a 5-person call each browser
  keeps 4 connections. This works for about 3 to 5 people; larger calls
  are not supported.
- The relay on 443 (chapter 13) works for group calls too: one login
  holds a relay for every other person in the call.
- **People on other servers** join the call from their own server's
  Movim (or Dino): your Movim takes only your users (chapter 14). Invite
  them to the private group first. Each side uses its own server's
  relay. Someone on a network that allows only port 443
  needs a relay on 443 on their own server; without one, they cannot
  join the call.
- **Calls off** (chapter 12): Movim has no relay, and at the start of
  each call the browser asks Google's servers (`stun.l.google.com`) for
  its public address, so Google sees it. Movim has no setting for this.

## Apps that make group calls

| App | Group calls |
|---|---|
| Movim (browser, chapter 14) | yes, in private groups |
| Dino (Linux) | yes, with other Dino users; with Movim not known |
| Conversations (Android) | no |
| Monal, Gajim, Converse.js, Monocles | not known |

## Steps

1. In Movim, open a private group (make one in Movim or in an
   app from chapter 10), then start a call from the group.
    - **Expect:** the others in the group can join the call.

## Check

A call in a private group in Movim connects 3 people, with picture and
sound for each.

Next: [17. Tor](17-tor.md).
