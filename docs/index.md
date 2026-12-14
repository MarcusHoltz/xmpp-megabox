---
title: Start here
description: What you get, what you need, and the one choice to make before chapter 1.
type: explanation
---

# Start here

This guide gets you to your own chat server and a
first chat on your phone. Every step says what to do and what you
should see.

## What you get

A chat server for you and the people you invite. Everyone on it gets:

| Feature | Notes |
|---|---|
| Contacts and online status | |
| Chat on several devices, with history | |
| Group chats, private and public | |
| End-to-end encryption (OMEMO) | In the recommended apps. Two versions that do not read each other: [OMEMO 1 and OMEMO 2](guide/omemo.md) |
| Sending files and pictures | |
| Voice and video calls, one to one | |
| Group voice and video calls | Only in some apps; see the calls chapter |
| A personal blog and shared community feeds | In the web app Movim |
| Profiles and avatars | |
| Phone notifications | |
| Bridges to Signal, WhatsApp, Telegram, Discord, Matrix, Mattermost, Steam, IRC, SMS | Optional; see the bridges chapter. Some need an account or a paid service of their own |

Files, message history, and group-room history are kept for `RETENTION`
(2 weeks by default), then deleted by the server. There is no separate
grace period.

**XMPP**: the open chat standard this server speaks. Servers run by
different people talk to each other. Your users can chat with people on
other XMPP servers. Set `FEDERATION=off` to keep the server local
instead; the front page follows that setting.

## What you need

- **A computer** with a web browser and a terminal. Chapter 4 sets up the
  tools.
- **A server**, one of two routes (below): Oracle Cloud's Always Free
  tier, or your own Debian 13 server, a VPS from any company or a box
  at home (chapter 19).
- **A credit or debit card** for the Oracle sign-up (Oracle route
  only). Oracle's Free Tier FAQ says:
    - The card is used "for account setup and identity verification".
    - "We do not accept debit cards with a PIN or virtual, single-use, or
      prepaid cards."
    - "Oracle may periodically check the validity of your card, resulting
      in a temporary 'authorization' hold."
    - "You will only be charged for services that you use that exceeds
      Always Free."
- **A domain name**, or a server address that never changes (below).
- **A phone or computer** to chat on.
- **Every account, key and password** the guide uses, with where each
  goes and where to get it: [Before you start](guide/00-secrets.md).

## What this is not

- **Not the simplest option.** If you only want chat and invites,
  [Snikket](https://snikket.org) is simpler. Pick this one if you also
  want web chat in the browser, blogs and communities, bridges to other
  chat apps, or chat that works on networks that block everything but
  web traffic.
- **One domain per server.** One server does not host chat for several
  separate domains.
- **No Movim Spaces**, and no promise of group calls for six or more
  people.
- **Basic server hardening only.** The guide sets up standard operating
  system and SSH hardening, a firewall and automatic updates. Anything
  beyond that is up to you.

## Your address

Your chat address looks like an email address. Pick how it looks:

| Choice | Your address looks like | You need |
|---|---|---|
| With a domain (pick this if unsure) | `you@chat.example.com` | A domain at any registrar |
| Without a domain | `you@203.0.113.10` | A server address that never changes |

Without a domain you get less:

- No Movim (blogs, communities, group calls in the browser).
- No group chats or file sharing with people on other servers, and
  other servers may refuse to talk to yours at all.
- Every address contains the server's IP, so a new IP renames every
  account.

## Two routes to a running server

| Route | Chapters, in order | Pick it when |
|---|---|---|
| Oracle Cloud Always Free | 0, 1, 2, 3, 4, 5, 6, 7, 8 | You want no monthly bill. Needs an Oracle account and a card. |
| Your own server: a VPS from any company, or a box at home | 0, 3, 4, 19, 7, 8 | You rent a VPS or run a box at home. Chapter 19 replaces 1, 2, 5 and 6. |

Both routes end with chapter 7 (`make deploy`) and chapter 8 (first
chat). Features 9 to 15 and the add-ons are the same on both.

![Route map of the guide: two routes to a running server, then features and add-ons](assets/diagrams/guide-route-map.svg)

## Check

You know which address you will use: with a domain, or without.

Next: [Before you start: every account, key and password](guide/00-secrets.md)
(both routes: Oracle, or your own Debian 13 server).
