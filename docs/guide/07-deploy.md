---
title: "Install the chat server: make deploy"
description: One command hardens the server, installs Docker, gets the certificate and starts chat.
type: tutorial
---

# 7. Install the chat server: `make deploy`

Starts from: `./admin.sh setup` shows `5 of 5 required done`
(chapter 6). Your own server: `3 of 3 required done`, or `.env`
written by hand (chapter 19).
Time: 11 to 15 minutes each run; the first run takes longer (Docker is
installed and every image downloaded).
Cost: nothing.

![Ports, DNS names, and what make deploy opens](../assets/diagrams/ports-and-dns-map.svg)

`make deploy` runs on your computer and does everything on the server:

1. On Oracle: checks, read-only, that the server still matches what
   Setup made. Your own server: skipped.
2. Hardens the server and installs Docker (Ansible, in a container on your
   computer): SSH hardening (password and key login both stay on), a
   firewall that opens only the chat ports, automatic security updates
   with a reboot at 10:00 UTC when one needs it (an update to Docker
   itself restarts every container: chat is offline for a few seconds),
   the server's time zone set to UTC.
   Open ports: 22 (SSH),
   443 (chat, web and certificates), 5222 and 5269 (chat), 3478 and 5349
   (calls), UDP 49152-65535 (the relay that carries calls). With
   `GEO_COUNTRIES` set, only to the countries you list (see
   [Who can connect](#who-can-connect)).
3. Copies this repo to the server (`~/xmpp-megabox`), plus the chat
   settings from `.env` (domain, admin email, preferences; never the
   Oracle values or the SSH password). The server's own data lives in
   `~/xmpp-megabox/data/`, which the copy leaves alone (chapter 18).
4. On the server: `make doctor` (DNS check), `make certs` (Let's Encrypt
   certificate), `make up` (starts Prosody, the `certs` service, which
   renews the certificate on its own, the `edge` service on port 443, and
   `anubis`, the bot check in front of the home page).

Run it again whenever you like. Each run rebuilds Prosody with the
newest packages and restarts it (chat is gone for a few seconds; apps
reconnect).

Every web address sends HSTS for one year: a domain that later stops
serving HTTPS stays HTTPS-only in visitors' browsers for a year.

## Steps

1. At the company that runs your domain's DNS, add these records
   next to the A record from chapter 6, step 7 (your own server:
   chapter 19, step 3). No domain: skip this step. With
   `chat.example.com` as your domain:

    | Type | Name | Value |
    |---|---|---|
    | A | `*.chat.example.com` | the server's address |
    | SRV | `_xmpps-client._tcp.chat.example.com` | priority 0, weight 5, port 443, target `chat.example.com` |
    | SRV | `_xmpps-server._tcp.chat.example.com` | priority 0, weight 5, port 443, target `chat.example.com` |
    | SRV | `_xmpp-client._tcp.chat.example.com` | priority 10, weight 5, port 5222, target `chat.example.com` |
    | SRV | `_xmpp-server._tcp.chat.example.com` | priority 10, weight 5, port 5269, target `chat.example.com` |
    | SRV | `_xmpps-server._tcp.conference.chat.example.com` | priority 0, weight 5, port 443, target `chat.example.com` |

    - `./admin.sh setup`, row "What is left", prints this list with your
      domain and the server's address filled in.
    - The wildcard A record covers every name the stack uses under your
      domain: `conference.`, `upload.`, `turns.`, `pubsub.`, `comments.`,
      `social.` and `join.` (chapter 11). Later chapters add no record
      for these names. DNS changes only when the server's address
      changes. (The email account in chapter 11 has its own records.)
    - Most DNS panels want the name without your registered domain: for
      `chat.example.com` registered as `example.com`, type `*.chat`.
      For the registered domain itself, most panels want `@`.
    - Cloudflare: set every record to "DNS only" (grey cloud). Proxied
      records break chat.
    - `conference.` is for group chats, `upload.` for files (a later
      chapter; the certificate covers it already), `turns.` for calls
      on networks that allow only port 443 (chapter 12; not needed with
      calls off), `pubsub.`, `comments.` and `social.` for blogs and
      communities (chapter 14; not needed with them off). The SRV
      records tell apps and other servers which port to use: 443 first
      (lower priority number wins), 5222 and 5269 for software that
      cannot use 443.
    - Already have SRV records on port 5223, or with priority 0 on 5222
      or 5269? Delete them: port 5223 is closed, and
      a priority-0 record on 5222 or 5269 ranks next to 443.
    - The last record lets other servers reach your group chats on 443.
      Without it they use 5269, and `prosodyctl check connectivity`
      (chapter 9) reports `xmpps-server` failed for `conference.`.
    - A record you just added can look missing for up to 30 minutes:
      resolvers that asked before it existed keep the "no record" answer
      that long (Cloudflare's setting). Checks that
      fail right after a DNS change: wait, then run them again.

2. In the repo folder, run `make deploy`.
    - **Expect, at the end:**

      ```
      doctor: chat.example.com -> 203.0.113.10
      doctor: conference.chat.example.com -> 203.0.113.10
      doctor: upload.chat.example.com -> 203.0.113.10
      doctor: turns.chat.example.com -> 203.0.113.10
      doctor: pubsub.chat.example.com -> 203.0.113.10
      doctor: comments.chat.example.com -> 203.0.113.10
      doctor: social.chat.example.com -> 203.0.113.10
      ...
      up: prosody running
      up: coturn running
      up: movim running, login only for chat.example.com
      up: wud running
      up: 8 containers stable for 30 s
      ```

    - No domain (chapter 3): one doctor line, `doctor: DOMAIN is this
      server's address (no domain), no DNS records`, and no `up: movim`
      line.
    - With `SIGNUP=gated` (chapter 11): `up: authentik running` and
      `up: signup flow applied` before the Movim line. With `PROFILES=`:
      no `up: coturn` line and no `turns.` doctor line (calls off,
      chapter 12), no `up: movim` line and no `pubsub.`, `comments.`,
      `social.` doctor lines (chapter 14).
    - With `OBSERVABILITY=full` (chapter 16): `up: grafana running
      (127.0.0.1:3000, SSH tunnel)` after the WUD line, and 4 more
      containers; the first time also two `geoip: dbip-... ` lines.
    - The last line comes after a 30-second wait: every container of
      the stack must still be running, with no restart and no health
      check failing. The count
      depends on what you turned on.
    - The front page is built before the containers start: Ansible
      renders `services/edge/index.html.j2` into
      `services/edge/www/index.html` with the
      values from `.env` (`SIGNUP`, `USER_INVITES`, `FEDERATION`,
      `PROFILES`, `RETENTION`, `OBSERVABILITY`, upload limits). After `up`, `make page`
      fills in the Tor and I2P addresses.
    - **If** `up: <container>: ...` and `up: N of M containers not
      stable (above). Stopped.`: each line names a container and what
      went wrong (`restarting, last exit code 1`, `restarted 3 times
      since this deploy started it`, `health check unhealthy`, `exited
      with code 1`), followed by its last 20 log lines. Containers with a
      health check: Prosody (asks itself for `/health`), coturn (one
      STUN request), the Authentik and Movim databases, the Steam
      gateway. Exit code 137
      means the container was killed, most often for lack of memory
      (`sudo dmesg | grep -i oom` on the server shows it). Fix what the log shows, then run `make deploy` again.
      `removed during the check` around 09:10 UTC: WUD (chapter 18) was
      replacing that container; run `make deploy` again.
    - **If** `doctor: ... resolves to 'nothing'`: the record from step 1
      is missing or not visible yet. Fix it or wait a few minutes, then run
      `make deploy` again.
    - **If** (Oracle) `tofu plan: changes pending` after you updated this repo:
      the new version changes the Oracle side (for example the call
      relay ports). Run `make oracle`, check the plan it prints (`0 to
      add, 1 to change, 0 to destroy` for a firewall change), type
      `yes`, then run `make deploy` again.
    - **If** (Oracle) `tofu plan: changes pending` without an update: the Oracle
      server no longer matches the saved state. Nothing was changed; ask
      for help before going on.
    - Short network drops are retried: every SSH connection to the
      server (Ansible's and the copy's) is tried up to 6 times.
    - **If** `make deploy` stops with `System is going down` or
      `UNREACHABLE`, between 10:00 and 10:05 UTC: the server restarts at
      10:00 UTC when an update needs it (the host layer sets this). Wait
      two minutes, run `make deploy` again.
    - **If** a download fails with `toomanyrequests`: Docker Hub lets
      one address download 100 images an hour without an account.
      The server uses 8 images from Docker
      Hub, and each build checks its base image again, so only many
      deploys within one hour reach the limit. Wait an hour, then run
      `make deploy` again.
    - **If** `ADMIN_EMAIL missing in .env`: open `./admin.sh setup`, row 4, `e`.
    - **If** `5222 not reachable from this computer with the country
      list: rolled back`: your computer is outside the countries in
      `GEO_COUNTRIES` (or on a VPN exit elsewhere). See
      [Who can connect](#who-can-connect).
    - **If** the certificate step fails with `404 ... Certificate not
      found`, `404 ... No order for ID` or `403 ... authorizations for
      these identifiers not found`: a fault at Let's Encrypt (it reads
      something it has just created from a copy of its database that is
      behind; lego, the certificate tool, does not retry). Nothing on
      your side is wrong. Run `make deploy` again later. It can happen
      several times in a row.

## Who can connect

Set in `.env` on your computer; `make deploy` applies a change. Every
`make deploy` writes the server's `.env` from yours: a change made in
the server's `.env` is gone after the next deploy.

**Countries: `GEO_COUNTRIES`.** Two-letter country codes,
comma-separated, for example `GEO_COUNTRIES=US,CA`. Empty or missing:
no country filter and no blocklist.

- New connections from addresses outside those countries are dropped
  on 5222, 5269, 3478 and 5349 (TCP) and 3478 and 49152-65535 (UDP).
  On 443 the server closes them before any encryption starts.
  Let's Encrypt's certificate check on 443 passes from anywhere.
- SSH (22) is not filtered.
- IPv6: every new IPv6 connection to those ports and 443 is dropped.
  Apps on an IPv6-only network need that network's IPv4 path.
- People from a listed country who are abroad, or on a VPN exit in
  another country, cannot connect. Neither can servers, monitors and
  testers outside the list (chapter 9).
- Tor and I2P are not filtered (chapters 17 and 20).
- Country data: IPFire Location data, CC BY-SA 4.0. The server fetches
  it every day at 02:47 UTC. A failed download keeps the last list; a
  list with under half the ranges of the last one is refused. The data
  is a guess per address range: a few addresses sit in the wrong
  country.
- When the list changes (first deploy, new codes), `make deploy`
  connects from your computer to 5222 to make sure you are not locked
  out. Run it from inside the listed countries: from outside, the
  server goes back to its previous list.
- Memory: the list (and the blocklist) only loads with 2 GB of memory
  free, at `make deploy` and at the daily refresh. Under that, `make
  deploy` stops with `REFUSED: MemAvailable ... kB under 2097152 kB`
  and the server keeps its last list. On a 2.5 GB server the first
  deploy loads it (before the chat services start), but the daily
  refresh finds only 1.4 GB free (calls, web and social running) and
  refuses.

**Threat blocklist: `BLOCKLIST`.** On whenever `GEO_COUNTRIES` is set;
`BLOCKLIST=off` turns it off.

- Addresses known for attacks and scans are dropped on the same ports
  (not 22, not 443). Sources: FireHOL level 1, IPsum level 3, CINS
  Army, AbuseIPDB (100 percent confidence, 30 days).
- Only addresses inside the listed countries are kept; the country
  filter already drops the rest. Tor exits are taken out (the Tor
  Project's exit list): the blocklist does not block a Tor exit in
  those countries.
- Refreshed every day at 03:17 UTC. A source that fails to download
  keeps the whole last list. At most 10,000,000 addresses.
- It cuts scans and first tries. It does not replace strong
  passwords. A wrong entry can block a real person: chapter 22 shows
  how to find and lift it.

**Connection limit.** Always on. An address that opens more than 300
new connections a minute to 443, 5222, 5269 or 5349 is blocked on all
chat ports and 443 for 1 hour. An app opens a few a minute. A deploy
that changes the firewall lifts every block.

**Wrong passwords.** Always on. After 5 wrong passwords from one
address within 30 seconds, the next login from it gets "temporary
failure" (`temporary-auth-failure`), even with the right password;
one more try is allowed every 6 seconds after that.

- People behind one address (a mobile carrier, an office) share the
  connection limit and this count.
- Logins on 443 count as one address: apps try 443 first (the SRV
  records in step 1), and the Movim web app logs in there too. So do
  all logins over Tor. One person guessing there delays those logins
  for everyone while it lasts. Logins on 5222 and the browser chat
  (chapter 13) count per address.

## Logs

**Logging level: `OBSERVABILITY`.** `off` (default, no line), `slim`
or `full`. Setup row 11 switches it; `make deploy` applies a change.

- `off`: Prosody errors, the front page's bot check (IP address,
  browser), coturn.
- `slim` adds: one line per web request (IP address, page, browser,
  time), one line per connection on 443 when it ends (IP address, name,
  bytes, seconds; connections the country filter drops are not
  logged), Prosody's `info` lines (with account names) and failed chat
  logins with the account and IP address. Successful logins are not
  logged with an IP address.
- `full` adds: every server journal line (containers and host: `sshd`,
  `sudo`) in a log store, country and network provider per IP address
  (DB-IP Lite), Prosody metrics, and Grafana dashboards reached through
  an SSH tunnel (chapter 16). `RETENTION=never` is refused at `full`.
- All keep the lines for `RETENTION`, then delete them. Lines written
  before a change stay until then.
- The front page's "What the server sees" card says what the level
  records.

## Check

`make deploy` ends with the `up:` lines above and no `Error` line.

Next: [8. First chat: accounts and apps](08-apps.md).
