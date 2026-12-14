---
title: "Before you start: every account, key and password"
description: Checklist of every account, key, password and token, where each one goes, and where to get it.
type: reference
---

# Before you start: every account, key and password

Starts from: you know which address you will use ([Start here](../index.md)).
Time: about 10 minutes to read. Each item is made in the chapter that
needs it.
Cost: nothing for the items every server needs. Some optional items
are paid services (marked).

This page lists every account, key, password and token this project
uses, in three parts:

1. **Checklist:** tick off what you have.
2. **Where each one goes:** the file and the exact line, or the screen
   where you type it.
3. **Where to get each one:** the website and the clicks, or the
   command that makes it.

Many items are made for you by the scripts. The checklist says which;
you only keep a copy of those.

## 1. Checklist

### Every server on Oracle needs (the guide's way)

Your own server or a home box instead of Oracle: skip the Oracle items
and the SSH password here; "Only if you use the feature" says what
replaces them.

- [ ] **Oracle Cloud account:** its sign-in email, password and cloud
  account name. You make it.
- [ ] **A credit or debit card** for Oracle's identity check. Oracle
  takes no debit cards with a PIN, and no virtual, single-use or
  prepaid cards.
- [ ] **Oracle API key:** a private key file and the file
  `~/.oci/config`. You make it in Oracle's console.
- [ ] **A domain** (for example `chat.example.com`) and the sign-in to
  the company that runs its DNS. Without a domain: a server address
  that never changes instead.
- [ ] **Admin email address:** for Let's Encrypt and as the server's
  contact address. You type it.
- [ ] **SSH password** for the user `debian` on the Oracle server: you
  type one, or the script makes one.
- [ ] **SSH key** for your computer to log in to the server. Made for
  you.
- [ ] **Backup key:** opens your backups. Made for you by the first
  `make backup`.
- [ ] **A password for each chat account** you make on the server
  (yours, and one per person). You choose them.

### Only if you use the feature

- [ ] **Signup page with a gate** (`SIGNUP=gated`): an email account
  that can send mail on SMTP port 465 (SMTP password; Forward Email is
  a paid service), and a Cloudflare Turnstile site key and secret key,
  or Cap on your own server instead (chapter 11).
- [ ] **Your own server or a home box instead of Oracle:** an SSH
  login (user and address) on it that runs `sudo` without a password.
  For a home box behind a router: the same for a small VPS (the
  relay).
- [ ] **Bridges**, per network you turn on:
    - Signal: Signal on your phone.
    - WhatsApp: WhatsApp on your phone.
    - Telegram: the phone number of your account, its password if you
      set one, and an API ID and API Hash.
    - Discord: your account's token.
    - Matrix: your home server's address, user name and password.
    - Mattermost: the server's address and your `MMAUTH_TOKEN` cookie.
    - Steam: user name, password and the two-factor code.
    - IRC: nothing.
    - SMS: a JMP account (paid service, about 5 USD a month).
- [ ] **Mirrored room** (one group chat copied into rooms on other
  networks): an account for the relay bot on your server and on each
  other network (for example a Matrix account and an IRC nick).

### Made on the server for you, nothing to do

`make deploy` makes these on the server, and `make backup` keeps them
(chapter 18):

- the call relay's secret, Movim's secret, each bridge's secret, the
  signup page's secrets;
- the Let's Encrypt account and certificate;
- the onion key (the Tor address) and the I2P key (the I2P address).

`make backup` also keeps what you make on the server later: your chat
accounts with their passwords, and each bridge's sign-in.

Made there and not kept by the backup:

- The password of the container updater's (WUD) web page. That page
  is off, and the server makes a new password when it is missing.
- With a relay (home box): a WireGuard key on each of the two boxes,
  made by `make deploy`. Only the public keys cross; a new box makes a
  new key, and `make deploy` sets up both ends again.

## 2. Where each one goes

### The file `.env`

Most values live in one file: `.env` in the repo folder on your
computer. The admin menu's Setup screen makes it and fills it in:
`./admin.sh setup` in the repo folder on your computer (chapter 6; your
own server: chapter 19). You can also add lines by hand with a text
editor.

Setup lists the values you enter in one numbered list, hardest first,
each with its state: bright still to do, dim with `✓` done, red with
`!` wrong (with the reason). Type a row's number: what it is, `e` to
enter it, `m` for this guide's text on it, `c` for a live check (rows
1, 2, 5, 6 and 7), `b` back. It checks each value as you type it, shows
the lines, and saves them to `.env` only after `y`. For the Oracle key
it also moves the downloaded key file into `~/.oci` and writes
`~/.oci/config`, each after asking. Row 5 creates the Oracle server and
saves its address. Each live check says what it sends
where before it asks. Start it again any time: it reads `.env` and
`~/.oci/config` each time. With no `DOMAIN` in `.env`, plain
`./admin.sh` opens Setup; after the domain is set, go back to the menu:
it starts again so every row uses the new name.

- One `KEY=value` per line, no spaces around `=`.
- A value with `$` or `#` in it goes in single quotes:
  `SMTP_PASSWORD='a#b$c'`. Inside single quotes, no `'`: docker
  compose then cannot read `.env` at all.
- `.env` is never committed (it is in `.gitignore`) and never copied
  to the server as a whole: `make deploy` sends the server only the
  lines it needs.
- After you change `.env`, run `make deploy`.

| Item | Line in `.env` | Written by |
|---|---|---|
| Oracle API key values | `OCI_CONFIG` (the config file's path), `OCI_TENANCY`, `OCI_USER`, `OCI_FINGERPRINT`, `OCI_REGION`, `OCI_KEY_FILE` | Setup row 1, read from `~/.oci/config` |
| SSH password | `SSH_PASSWORD_HASH='$6$...'`; also `SSH_PASSWORD=...` when Setup made the password | Setup row 3 (it asks) |
| Server address | `SERVER_IP=203.0.113.10` | Setup row 5, from OpenTofu |
| Oracle availability domain | `OCI_AD_INDEX=0` | Setup row 5 |
| Domain | `DOMAIN=chat.example.com` | Setup row 2 (it asks) |
| Admin email | `ADMIN_EMAIL=you@example.com` | Setup row 4 (it asks) |
| Backup key | `BACKUP_KEY=AGE-SECRET-KEY-...` | the first `make backup` |
| Email for the signup page | `SMTP_HOST=smtp.forwardemail.net`, `SMTP_PORT=465`, `SMTP_USERNAME=signup@chat.example.com`, `SMTP_PASSWORD='...'` | you |
| Turnstile keys | `SIGNUP=gated`, `TURNSTILE_SITEKEY=...`, `TURNSTILE_SECRET='...'` | you |
| Own server or home box | `SERVER_IP=` the address people connect to (with a relay: the relay's), `SERVER_SSH=you@203.0.113.7` (the box you deploy to) | you |
| Relay VPS | `RELAY=you@198.51.100.5` | you |
| Bridges on | `bridges` added to `PROFILES`, the networks in `BRIDGES=signal,telegram,...` | you |
| Welcome message for new accounts (chapter 11) | `WELCOME_MESSAGE='Hi $username, ...'` | Setup row 13 (it asks) |

### Other places

| Item | Where | How |
|---|---|---|
| Oracle private key | the downloaded `.pem` file (named like `you@example.com-2026-11-24T15_45_53.371Z.pem`), in `~/.oci/` on your computer | `mkdir -p ~/.oci && mv FILE ~/.oci/ && chmod 600 ~/.oci/FILE` (`FILE`: its name) |
| Oracle config | `~/.oci/config` on your computer | paste Oracle's preview, set `key_file=` to the key's full path; it must be inside `~/.oci/` |
| SSH key | `deploy/.cache/ssh/id_ed25519` in the repo folder | Setup row 5 makes it; for your own server, chapter 19 steps 1 and 2 |
| Chat account passwords | on the server, in Prosody | `prosodyctl adduser` asks for the password twice (chapter 8, step 2) |
| Bridge sign-ins | your chat app | the gateway's "Register" command opens a form with the network's fields (chapter 21) |
| Relay bot passwords | `matterbridge.toml` next to `.env` (never committed) | under `[xmpp.a]` the bot's `Jid` and `Password`, then each network's account |
| JMP (SMS) | your chat app | nothing on the server; JMP's sign-up |

### Keep a copy off this computer

Keep these somewhere else too (a password manager, a USB stick). Each
line says what you lose without it:

- `.env`: the backup key and every value above. Without it no backup
  can be opened.
- `~/.oci/config` and the Oracle private key: without them the scripts
  cannot reach Oracle.
- `deploy/.cache/ssh/`: without it your computer cannot log in to the
  server with the key.
- `deploy/terraform.tfstate`: OpenTofu's record of your Oracle server.
  Without it, Setup row 5 sees no server and offers to create one.
- `matterbridge.toml`, if you use a mirrored room: `make backup` does
  not hold it.
- `backups/`: the backups themselves.

## 3. Where to get each one

### Oracle Cloud account

1. Open <https://www.oracle.com/cloud/free/>, click **Start for free**.
2. Email: one you read; Oracle sends a link to it.
3. Password: 8 to 40 characters, with 1 lowercase, 1 uppercase, 1
   number and 1 special character; no names, email address, spaces,
   or `` ` ~ < > \ ``.
4. Cloud account name: you pick it. Write it down: the sign-in page
   asks for it, and it is not your email.
5. Card: **Add payment verification method**, **Credit Card**.

Every click: chapter 1.

### Oracle API key

1. Sign in at <https://cloud.oracle.com>.
2. Profile icon (top right), **User settings**, tab **Tokens and
   keys**, **API keys**, **Add API key**.
3. Keep **Generate API key pair** selected, click **Download private
   key**, then **Add**.
4. Oracle shows a "Configuration file preview". Click **Copy**.
5. On your computer: move the private key into `~/.oci/`, run
   `chmod 600` on it, paste the preview into `~/.oci/config`, and set
   `key_file=` to the key's full path.

Every click and the check: chapter 5.

### Domain and DNS

- Buy a domain at any registrar (chapter 3).
- Your sign-in at the company that runs the domain's DNS (often the
  registrar) is what you need: chapter 6 has you add an A record there
  (your own server: chapter 19), chapter 7 the other records.

### Admin email

Any address you read. It becomes the Let's Encrypt account's address
and the contact address your server shows to other servers and apps.

### SSH password and SSH key

Setup row 3 asks for the password (16 characters or more, no
`'`). Press Enter and it makes one: read it with
`grep SSH_PASSWORD= .env`. A password you type is not saved, only its
hash: keep it yourself. Row 5 makes the SSH key.

Once the Oracle server exists, leave `SSH_PASSWORD_HASH` as it is: the
server was made with it, and a new hash makes OpenTofu plan to replace
the server with a new, empty one, so `make deploy` stops.

### Backup key

`make backup` on your computer. The first run prints
`backup: new BACKUP_KEY in .env`.

### Chat account passwords

You choose them when you make the accounts (chapter 8).

### Email for the signup page (`SIGNUP=gated`)

Any provider with SMTP on port 465 (SSL from the first byte) whose
login name is the sending email address. The steps below are for
Forward Email; other providers: chapter 11, "Email account for a gated
signup".

1. At <https://forwardemail.net>: make an account, pick a paid plan,
   add your domain (**My Account**, **Domains**).
2. Under your domain, **Outbound SMTP**: add the DNS records it lists.
3. **Mailboxes**: make one named `signup`, turned on.
4. **Generate Password** for that mailbox. Copy it: it is shown once.
   That is `SMTP_PASSWORD`.

Every click: chapter 11, "Email for the signup page".

### Turnstile keys (`SIGNUP=gated`)

1. Cloudflare dashboard, **Turnstile**, **Add widget**. Widget name:
   anything.
2. Hostnames: `chat.example.com` (your domain). It
   covers `join.` too. The field takes no wildcard (`*`); the domain
   need not be on Cloudflare. Widget mode: **Managed**. Pre-clearance:
   off. DNS: nothing to add, the wildcard from chapter 7 covers it.
3. **Create**, then copy the site key (`TURNSTILE_SITEKEY`) and the
   secret key (`TURNSTILE_SECRET`).

### Own server, home box, relay

- A VPS: the company that rents it gives you its address and a login.
  A box at home: the login you made on it. Either way the user needs
  `sudo` without a password (chapter 19 lists what the box needs).
- `ssh-copy-id` puts your SSH key on it; it asks for that login's
  password once (chapter 19).

### Bridges

Each person registers with the gateway from their own chat app; the
form asks for these:

- **Signal:** the gateway sends a QR code; scan it in Signal on your
  phone (Settings, Linked devices).
- **WhatsApp:** the same, with WhatsApp's Linked devices.
- **Telegram:** API ID and API Hash from
  <https://my.telegram.org/apps>. The form asks for those, the phone
  number, and your Telegram password if you set one; then a code
  arrives in your official Telegram app.
- **Discord:** the token, from a web browser:
    1. Open <https://discord.com/app> and sign in.
    2. Press `F12`, click the **Network** tab.
    3. Click another text channel.
    4. Click the request `messages?limit=50`.
    5. Under **Request Headers**, copy the value of `Authorization`.
    6. Stay signed in there: signing out ends the token.
- **Matrix:** your home server's address, user name and password, from
  your Matrix account.
- **Mattermost:** sign in to Mattermost in a web browser, press `F12`,
  **Storage** (Firefox) or **Application** (Chrome), **Cookies**, your
  Mattermost site: copy `MMAUTH_TOKEN`.
- **Steam:** your Steam user name and password; the two-factor code
  when the gateway asks.
- **IRC:** nothing to get.
- **SMS:** a number from <https://jmp.chat> (paid).
- **Mirrored room:** make the relay bot's account on each network
  yourself; on your server with `prosodyctl adduser` (chapter 8).

Each network's own page (chapter 21) has the full steps and the
network's warnings.

## Check

- You know which boxes in part 1 apply to you.
- The card and the domain (without a domain: the fixed address) are on hand:
  chapters 1 and 3 need them. The other boxes get ticked in the
  chapters that make them.

Next: [1. Oracle Cloud account](01-oracle-account.md). Your own Debian 13
server instead: [3. Domain name](03-domain.md), then
[4. Desktop tools](04-desktop-tools.md), then
[19. Your own server](19-home.md).
