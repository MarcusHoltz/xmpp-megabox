---
title: Domain name
description: Buy a domain and pick the chat domain, the domain itself or a name under it, or go without a domain.
type: tutorial
---

# 3. Domain name

Starts from: you know which address you will use ([Start here](../index.md)).
Time: about 10 minutes to buy a domain.
Cost: a domain costs a yearly fee at the registrar. Nothing else here
costs money.

- **Domain**: a name like `example.com`, rented yearly from a
  **registrar** (the company that sells it).
- **DNS**: the records that turn a name into your server's address. The
  registrar, or a DNS service such as Cloudflare, keeps them for you.

## Steps

1. If you have no domain, buy one at any registrar. Any name and
   any registrar work.
    - **Expect:** you can sign in at the registrar (or your DNS service)
      and see a page listing the domain's DNS records.

2. Pick the chat domain: the domain itself, `example.com`
   (recommended), or a name under it, such as `chat.example.com`. Your
   addresses will look like `alice@example.com` or
   `alice@chat.example.com`. [Domain itself or a name under
   it](#domain-itself-or-a-name-under-it) compares the two.
    - **If** you pick the domain itself: its A record must point at the
      chat server. A website or anything else on `example.com` has to
      move.
    - Nothing to type yet. Chapter 6 tells you when to add the first DNS
      record, after the server exists and has an IP address (your own
      server: chapter 19, step 3). Chapter 7 adds the rest.
    - **If** you use Cloudflare for DNS: every record for the chat server
      must be "DNS only" (grey cloud). Proxied records break chat.

## Domain itself or a name under it

The part after @ is every account's permanent name. The usual advice
is the domain itself, `alice@example.com`, as with email: a `chat.` or
`xmpp.` in the address is hard to take out later.

**The domain itself, `example.com`**

- Good:
    - Short addresses, the same shape as email.
    - No extra part for people to remember.
    - Never needs a rename to drop a `chat.` or `xmpp.` later.
- Bad, on this server:
    - The A record of `example.com` must point at this server. The
      server gets its certificate for `example.com`, serves the web
      chat, browser connections and invite pages at
      `https://example.com/`, and Setup's Domain check compares that
      A record with the server's IP.
    - A website or any other service on `example.com`
      has to move to another name or stop.
    - The parts of the server become names directly under the domain:
      `conference.`, `upload.`, and with features `join.`, `turns.`,
      `pubsub.`, `comments.` and `social.`. None of them may already be
      in use. Chapter 7 adds a record for each.

**A name under it, `chat.example.com`**

- Good:
    - `example.com` and every other name under it stay where they are.
      Only `chat.example.com` and the names under it point at this
      server.
    - Fits a domain that already runs many services on many hosts.
- Bad:
    - Every address carries `chat.` for good. Changing it later is a
      new address for every account: contacts add it again, group
      memberships and encryption (OMEMO) trust start over. Few apps
      can move an account.
    - Longer addresses, one more part to remember.
    - Choose the name once. `xmpp.` is the clearest; `chat.` is easier
      for new users to remember.

**The domain itself with the server on another name**

XMPP allows `alice@example.com` with the server on `xmpp.example.com`:
SRV records in the DNS of `example.com` tell apps and other servers
which host to use, the way MX records do for email. This server does
not support it. Only the certificate part exists: `CERTS=dns:<provider>`
in `.env` gets the certificate for `example.com` through the DNS
provider's API (DNS-01).

## No domain

Your address uses the server's IP address, for example
`you@203.0.113.10`. Let's Encrypt gives the IP a certificate that lasts
about 6 days (160 hours); the server renews it on its own. To use it,
enter the server's IP instead of a domain in Setup's Domain row
(chapter 6; your own server: chapter 19); it also sets
`PROFILES=calls,web`.

- **Works:** chat, history, groups among your own users, files (served
  at `https://203.0.113.10/file_share/...`), the web chat (chapter 13),
  calls through your relay on 3478 and 5349, push, invites, apps on port
  443 that send the XMPP marker (ALPN; most do).
- **Other servers:** chat with users on other servers can work both
  ways, and your users can join their groups. Some servers refuse
  addresses without a name.
- **Does not work:**
    - People on other servers cannot join your groups
      (`conference.203.0.113.10` has no name they can look up).
    - No blogs, communities or Movim (they need names under a domain).
    - No `SIGNUP=gated` page (it needs `join.` under a domain).
    - No relay on port 443 (it needs `turns.` under a domain), so calls
      from networks that allow only 443 may fail.
    - Apps that send no ALPN cannot use port 443 (they use 5222).
- The server needs an IP address that never changes. A new IP renames
  every account.

## Check

You have a domain and picked the chat domain: `example.com` itself, or
a name under it such as `chat.example.com`. Or you go without a domain
and know its limits.

Next: [4. Desktop tools](04-desktop-tools.md)
