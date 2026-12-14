---
title: Backups and updates
description: Encrypted backups on your computer, restoring them, and the updates the server installs by itself.
type: how-to
---

# 18. Backups and updates

Starts from: `make deploy` ends without an error (chapter 7).
Time: about 5 minutes for a backup.
Cost: nothing; the backup files take disk space on your computer.

Covers: an encrypted copy of the server's data on your computer,
putting it back, moving the whole server, and the updates the server
installs by itself.

## Where the data is

- Everything the server keeps is in one folder on it:
  `~/xmpp-megabox/data/`, one folder per part (`prosody-data`, `lego`,
  `tor-data`, `movim-db`, `bridge-signal`, ...). Docker keeps nothing of
  its own.
- `make deploy` never touches `data/`: it copies the repo around it.
- The secrets are in `data/` too (the certificate's key, the onion's
  key, passwords the server made). A copy of the folder is as private
  as `.env`.
- Most folders belong to the program that uses them, not to you: `ls`
  or `tar` as your user cannot read them all. `make backup` and `make
  pack` read them as root.
- Removing `data/` (or the folder above it) removes the server's
  accounts, messages and keys. Nothing else holds them; make a backup
  first.

## Back up

1. On your computer, in the repo folder: `make backup`.
    - **Expect:** `backup: backups/chat.example.com-<time>.tar.age
      (<size>)`. The first run also prints `backup: new BACKUP_KEY in
      .env`.
    - Chat stops while the data is copied, then everything that was
      running starts again. Apps reconnect on
      their own.
2. After the first run, keep a copy of `.env` somewhere other
   than this computer (a password manager, a USB stick).
    - The backups can only be opened with `BACKUP_KEY` from `.env`.
      Lose `.env` and every backup is lost with it.
    - `.env` also holds your other secrets: keep the copy private.

## What a backup holds

- Accounts, contacts, message archives, groups, circles, blogs and
  uploaded files (Prosody's data).
- The certificate and its Let's Encrypt account: a restore needs no new
  certificate.
- The onion's key (chapter 17), so the onion address stays the same.
- The I2P key (chapter 20), so the I2P address stays the same.
- Movim's database and its web push keys, the call relay's secret, and
  the signup page's database and secrets when you use them.
- With bridges on (chapter 21): every gateway's data (sign-ins,
  contacts) and the gateways' secrets.
- Not: caches the server makes again, logs, and `.env` (it is on your
  computer already).

## Check

- `make backup` ends with the `backup: backups/...` line and a size.
- The archive has one folder per part of `data/`. With calls, Movim
  and Tor on, it holds `lego`,
  `movim-cache`, `movim-db`, `movim-secret`, `prosody-data`, `tor-data`
  and `turn-secret`; with I2P on (chapter 20) also `i2pd-data`; with
  bridges on, also `bridge-secrets` and one `bridge-<name>` per
  network; with `OBSERVABILITY=full` (chapter 16) also
  `victoriametrics`, `grafana` and `grafana-secret` (not the log
  store, and not `grafana/plugins`: Grafana downloads its two pinned
  plugins again at start).
- The archive grows with uploads, which stay for `RETENTION` (2 weeks
  unless set); message archives and group-room history follow the same
  schedule. Bridges store every picture and video that comes in from
  the other network as an upload: with bridged accounts in busy groups,
  most of the archive is uploads.

## Restore

Puts a backup back on the server named in `.env`: the same server, or a
new one after the old one is gone.

1. **New server only:** make the new server (chapter 6; your own
   server: chapter 19, steps 1 to 3) with the same `.env` values
   (`DOMAIN`, `PROFILES`, `SIGNUP`), point the DNS records at its
   address (chapter 7), then `make deploy`.
    - **Expect** (Oracle) from Setup row 5, `e`: `Created. Saved in .env:
      OCI_AD_INDEX=0, SERVER_IP=203.0.113.20` (yours differ). Row 2,
      `c`, then shows `points at 203.0.113.10, not 203.0.113.20` while
      the records still name the old server. Point them at the new
      address and check again: `chat.example.com points at
      203.0.113.20.`
    - **Expect** from `make deploy`: the `up:` lines. This server
      has its own empty data, a new certificate and a new onion address
      for now.
2. `make restore BACKUP=backups/<file>.tar.age`.
    - **Expect:** `restore: backups/<file>.tar.age decrypts in full,
      sha256 <sum>` (the whole file is read once before anything goes
      to the server), one `restore-tar: <folder> restored` line per
      folder, `restore-tar: the data it replaced is in
      data/.restore-<time>/before`, `Skip renewal: The certificate
      expires at ...` (the restored certificate, no new one), then the
      `up:` lines. The old accounts, groups,
      files, certificate and onion address are back.
    - Chat stops during the restore. Everything on the server since
      the backup was made is replaced by the backup.
    - The server checks the archive in full before it replaces
      anything: a damaged or cut-off file, a wrong `BACKUP_KEY` or a
      connection that drops stops the restore with the data as it was.
3. Once the restored server checks out (your apps log in, the
   old messages are there), move the replaced data off the server's
   disk. On the server: `cd xmpp-megabox && ls data/` shows the
   `.restore-<time>` folder; it holds the data from before the
   restore (`before/`) and needs as much space as that data.
    - A backup made on an amd64 server restores on an arm64 one (such
      as Oracle's) the same way.

## Move the server

The whole server is the `xmpp-megabox` folder. To move it to another
box as it is (accounts, messages, keys, certificate, onion and I2P
addresses), without a backup key:

1. On your computer, in the repo folder: `make pack`.
    - **Expect:** `pack: backups/chat.example.com-stack-<time>.tar
      (<size>), sha256 <sum>; it holds every secret: keep it like
      .env`. Chat stops while the folder is copied, then starts again.
    - The file is not encrypted: it holds `data/` and the server's
      `.env`. Keep it where you keep `.env`, with the `<file>.tar.sha256`
      next to it: `make unpack` needs both.
2. **New box:** make the new server and point the DNS records at
   it, as in Restore step 1 above, but stop before `make deploy`.
3. `make unpack PACK=backups/<file>.tar`.
    - **Expect:** `unpack: xmpp-megabox on the server, sha256 <sum>;
      next: make deploy`.
    - It writes only where `xmpp-megabox` does not exist yet on that
      server: `unpack: xmpp-megabox exists on the server; nothing
      written` otherwise. It needs `sudo` without a password for the
      SSH user (Oracle's `debian` has it).
    - `unpack: <file> is not the file make pack wrote; nothing sent`:
      the file changed since `make pack`. Use another pack, or run
      `make pack` again while the old server still runs.
    - `unpack: the file came in incomplete`: move `xmpp-megabox` away
      on the server and run it again.
4. `make deploy`.
    - **Expect:** `Skip renewal: The certificate expires at ...`, the
      same `up: onion` address as before.
5. Stop the old server (`cd xmpp-megabox && docker compose
   stop` on it), so the two do not both answer for your domain.

## Updates the server does on its own

![The server's timetable: scheduled jobs in UTC and which images update themselves](../assets/diagrams/server-timetable.svg)

- Debian and Docker updates install every day (`unattended-upgrades`,
  set up by `make deploy`). When one needs a restart (a new kernel),
  the server restarts at 10:00 UTC. Chat is gone for a short while
  (about 30 seconds), then everything starts again by itself; apps
  reconnect.
- Check after any restart: `make deploy` ends without an error.
- Containers: WUD (What's Up Docker) runs on the server. Once a day,
  at 09:10 UTC (before the 10:00 UTC restart), it asks each registry whether a new image sits behind
  the tag a service uses (`latest` for most; see "Versions" below).
  When one does, WUD downloads it, then stops, recreates and starts
  that one service with the same settings. The service is down for
  about 2 seconds; the download comes first.
- The tags in `compose.yaml` never change, so your copy of the repo
  and the server stay in step. WUD still leaves a copy of the file as
  `compose.yaml.back` on the server after each update.
- WUD skips the images built on the server (Prosody, Tor, the IRC
  gateway): `make deploy` rebuilds those (below).
- WUD can control every container on the server (it has Docker's
  socket, which is the same as root). It has no web page and opens no
  port.

## Versions

Anything that faces the internet runs the newest release.

- Images from a registry use `latest`, or the image's own newest tag
  (`latest-arm64` / `latest-amd64` for the Signal and WhatsApp
  gateways); WUD keeps them current.
- The images built on the server (Prosody with its community modules,
  lego and Converse.js; Tor; the IRC gateway) are rebuilt from scratch
  with the newest Debian base and packages on every `make deploy`.
  Each run therefore restarts Prosody: apps reconnect by themselves.
- Pinned on purpose:
  - PostgreSQL (Authentik's and Movim's databases): major version only
    (`16-alpine`, `18-trixie`). A new major cannot read the old data
    folder; patches still arrive through WUD.
  - Authentik: one release line (`2026.11`); patches arrive through
    WUD. Authentik must be upgraded line by line, in order, and cannot
    go back (below).
  - WUD itself (`9.8.0`): it holds Docker's socket, so a bad image
    would own the server.
  - `OBSERVABILITY=full` (chapter 16): Grafana keeps one release line
    (`13.3`; patches through WUD) because its plugin list in
    `compose.yaml` matches that line; its two plugins are pinned
    (`victoriametrics-logs-datasource` 0.34.0, `prometheus` 13.3.2).
    VictoriaLogs (`v1.55.0`), VictoriaMetrics (`v1.158.0`) and Fluent
    Bit (`5.2.1`) are pinned exactly and WUD leaves them alone: none
    faces the internet, and a new release can change the stored data.
    To move one: change its tag in `compose.yaml`, read its release
    notes, `make deploy`.
  - The tools that run on your computer (`deploy/`): they hold the
    server's SSH key, and on Oracle the Oracle API key.

### Moving Authentik to its next release line

Authentik's rule: upgrade to the newest patch of your line first, then
to the next line, one line at a time, never skipping one. WUD already
keeps you on the newest patch of your line.

1. `make backup` (Authentik cannot be downgraded).
2. In `compose.yaml`, in both `authentik-server` and
   `authentik-worker`, change `2026.11` to the next line in the
   `image:` line and in the `wud.tag.include` label (for example
   `2027.2` and `^2027\\.2$$`). Next line: the release notes at
   docs.goauthentik.io.
3. `make deploy`.
   - **Expect:** `up: authentik running` and `up: signup flow applied`.

## Gotchas

- `make restore` stops with `restore: <file> does not decrypt in full
  with BACKUP_KEY; nothing sent` when the file is damaged or cut off,
  or `BACKUP_KEY` in `.env` is not the one it was made with.
- `restore-tar: the archive is broken`, `... came in incomplete` or
  `... no data folder of this stack`, each with `nothing replaced`:
  the server's data is as it was, and `restore-tar: failed (1),
  containers started again` follows. The `.restore-<time>/in` folder it
  names holds what came out; move it away, then run `make restore`
  again.
- The connection drops during `make restore`: chat stays stopped. Run
  `make restore` with the same file again.
- Restoring parts this server does not run (Movim's data while
  `PROFILES` has no `social`) puts the data back, but nothing uses it
  until that part is turned on.
- WUD runs at 09:10 UTC. A `make deploy` that ends just after 09:10
  UTC can meet WUD restarting a service: run `make deploy` again.
- `backups/` is in `.gitignore` and never goes to the server.
- `tar: ... socket ignored` lines in the output are Movim's sockets;
  they are made again at start.

Next: [20. I2P](20-i2p.md).
