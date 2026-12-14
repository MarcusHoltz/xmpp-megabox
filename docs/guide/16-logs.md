---
title: Logs
description: What the server logs at OBSERVABILITY off, slim and full, how long it keeps it, how to read it, the traffic report and the Grafana dashboards.
type: how-to
---

# 16. Logs

Starts from: `make deploy` ends without an error (chapter 7).
Time: a minute to switch the level; a few minutes for the traffic
report.
Cost: nothing; the logs take disk space on the server (at most 10% of
the disk, at most 4 GB; `full` adds up to 5.5 GB plus Grafana's 270 MB
of plugins, plus the metrics store, which has no size cap and grows
about 35 MB a day, kept for `RETENTION`) and, at `full`, about 650 MB
of memory (Grafana 345, VictoriaMetrics 135, VictoriaLogs 120, Fluent
Bit 45).

Covers: the logging level (`OBSERVABILITY`), what each level writes,
how long lines are kept (`RETENTION`), where they are and how to read
them, the traffic report (GoAccess) and the Grafana dashboards
(`full`).

## The level: `OBSERVABILITY`

Three values in `.env`:

- `off` (default; no `OBSERVABILITY` line in `.env`): Prosody errors,
  the bot check, and what Authentik and Movim print (below).
- `slim`: those lines plus access logs and Prosody's `info` lines.
- `full`: `slim` plus a log store, Prosody metrics and Grafana
  dashboards, reached through an SSH tunnel.

`make doctor` refuses any other value.

1. `./admin.sh`, screen Setup, row "Observability" (row 11);
   `e` steps `off`, `slim`, `full`, then back to `off`. Or set
   `OBSERVABILITY=` in `.env` by hand.
2. `make deploy`.
    - **Expect:** it ends without an error. It recreates edge and
      Prosody; Docker does not restart. At `full` it also starts
      `victorialogs`, `fluent-bit`, `victoriametrics` and `grafana`
      (`up: grafana running`).

Lines written before a change stay until `RETENTION` deletes them. The
front page's "What the server sees" card follows the level.

## What `off` writes

- Prosody: errors only.
- The front page's bot check (Anubis): one line per request it lets
  through, with the IP address, the rule and the browser.
- coturn: a call through the relay writes no line.
- Authentik and Movim: what they print.

## What `slim` adds

- Every web address: one line per request, with the address asked for,
  the client's IP address, time, request, status, bytes, referrer and
  browser (GoAccess `VCOMBINED` format).
- Port 443: one line per connection when it ends, with the client's IP
  address, the name asked for, the ALPN, where it went, bytes and
  seconds. Connections the country filter drops are not logged.
- Prosody at `info`, with account names and no IP address:
    - a new account: `User account created: <address>`; the web line
      for `POST /register` has the IP address;
    - a login: `Client connected`, `Stream encrypted`, `Authenticated
      as <address>`, then `Client disconnected`. For an app on port
      443, the port-443 line for the same connection has the IP
      address;
    - connections to and from other servers.
- Failed chat logins, with the account and the IP address. Over port
  443, Tor and I2P the IP address is the edge's, not the client's.
  Prosody logs successful logins without an IP address.
- `Too many failed logins from <address>` (`warn`): Prosody allows 5
  failed logins per 30 s per address, then answers
  `temporary-auth-failure` until it clears (about 30 s after the
  failures stop). Over port 443, Tor and I2P every app shares the
  edge's address, so one stranger's failures block every app on that
  path; port 5222 keeps each app's own address.

Joining a group chat writes no line at any level.

## What `full` adds

- **Every journal line in one store.** Fluent Bit runs as root and
  reads the server's whole journal: the stack's containers and the
  host (`sshd`, `sudo`, `systemd`, the kernel). It sends every line to
  VictoriaLogs. Anyone with Grafana sees them.
- **Country and network provider** for the IP address of each web,
  port-443 and failed-login line (DB-IP Lite). A server timer fetches
  the files on the 3rd of each month (`make geoip` does it by hand).
- **Prosody metrics**: connections, group chats, uploads. Prosody
  serves `/metrics` only to the stack's internal `metrics` network;
  from outside it answers 403 or 404.
- **Grafana** with nine dashboards: Web traffic, Bots and scanners,
  Edge connections (port 443), XMPP logins (failed), XMPP server
  health, Server logins (SSH and `sudo`), Server events, Server
  explorer, Pipeline. It listens on the server's `127.0.0.1:3000`
  only.
- **Caps**: the log store keeps at most 5 GB (oldest days go first),
  Fluent Bit buffers at most 512 MB while the store is down. Both
  stores keep data for `RETENTION`.
- **Backups** (chapter 18) include the metrics store and Grafana, not
  the log store.

Open Grafana:

1. `./admin.sh`, screen Logs, row "Grafana (SSH tunnel)". It
   prints an `ssh -L 3000:127.0.0.1:3000` command. Run it on your
   computer, in the repo folder; leave it open.
2. Open `http://localhost:3000/`, user `admin`. The password:
   on the server, in `xmpp-megabox`, `cat data/grafana-secret/admin_pass`.
    - **Expect:** folder `xmpp-megabox` with the nine dashboards.
    - **If it fails:** Grafana reads that file only on its first
      start. After a password change in Grafana, or a new file, run
      `./admin.sh`, screen Logs, row "Grafana password back to the
      file".

Clients on port 443, Tor and I2P reach Prosody through another
container, so their failed logins carry that container's private
address. XMPP logins labels it "internal (443, Tor or I2P)"; for port
443, Edge connections has the real address at the same time.

Back from `full` to `slim` or `off`: `make deploy` stops the four
services and the timer. Their data stays in `data/victorialogs`,
`data/victoriametrics` and `data/grafana` until you move it. Going
back to `full` later picks it up again. To free the space, on the
server, in `xmpp-megabox`, move the folders out of the stack, for
example `sudo mv data/victorialogs data/victoriametrics data/grafana
/var/tmp/`.

Grafana uses port 3000 on the server (`127.0.0.1` only). On your own
server or home box (chapter 19), something else on port 3000 stops
`make deploy` at `full` with Docker's `port is already allocated`.

### When something looks wrong at `full`

- A panel says "No data": some stay empty on a quiet server. Anubis
  decisions and XMPP logins only fill when those happen. Widen the time range at the top right (last 7 days).
- Every log panel is empty, or the newest line is minutes old: open
  `./admin.sh`, screen Server, row "Containers". `fluent-bit` or
  `victorialogs` not up: `make deploy`. `fluent-bit` stops at start
  when the geo files in `data/geoip` are missing; `make deploy`
  fetches them again. Both up: the Pipeline
  dashboard shows lines in, lines out and retries.
- VictoriaLogs was down: Fluent Bit keeps up to 512 MB of lines on
  disk and sends them when it is back. Past 512 MB it drops the
  oldest; the journal still has them (`journalctl`, below).
- Countries and networks missing on new lines: row "Containers" shows
  how the monthly geo refresh last ended; `make geoip` on the server
  runs it by hand.
- Grafana restarts over and over after a restore or a first `full`:
  it downloads its two plugins from grafana.com at start and stops
  when it cannot reach it. It starts by itself once grafana.com
  answers; chat is not affected. Apart from that download, Grafana
  makes no calls out: usage statistics, update checks and the news
  feed are switched off.
- Grafana does not take the password: row "Grafana password back to
  the file" (above).

## How long lines are kept: `RETENTION`

`RETENTION` in `.env` sets one period for files, message history,
group chat history and logs (default `2w`, two weeks). Allowed values:

| Value | Meaning |
|---|---|
| `<n>d` | `n` days |
| `<n>w` | `n` weeks |
| `<n>y` | `n` years |
| `never` | no time limit |

Run `./admin.sh`, screen Setup, row "Retention" (row 12), `e`, then
the value; it refuses what `make doctor` refuses. Then `make deploy`.

From `1d` to `100y`. Write the value bare: `RETENTION=4w`, no quotes,
no spaces, no comment on the line. `make doctor` and `make deploy`
refuse anything else, and `never` at `full` (the log and metrics
stores need a period). The same holds for `OBSERVABILITY`.

With `RETENTION=never`:

- logs are kept with only the journal's size cap (10% of the disk, at
  most 4 GB);
- an account its owner deletes is disabled and never removed.

## Where the lines are

Every container writes to the server's system journal. Lines survive a
container recreate and are deleted after `RETENTION` (one journal file
per day). The same journal holds the host's own logs (`sshd`, `sudo`),
with the same `RETENTION`. fail2ban writes to its own file,
`/var/log/fail2ban.log`, not the journal.

On the server, in `xmpp-megabox`:

- `docker compose logs --tail 50 <service>`: the current container's
  recent lines.
- `sudo journalctl CONTAINER_NAME=xmpp-megabox-<service>-1 --since
  today`: the same, including lines from before the last recreate.
- `sudo journalctl -t sshd-session -t sshd -t sudo --since today`:
  logins to the server and `sudo`.

`./admin.sh`, screen Logs, has these as rows ("Container log",
"Follow a container live", "Logins to the server", "fail2ban log",
"Log disk use"), and at `slim` and `full` rows that pick the lines
above out of the journal: "Failed chat logins", "Accounts created or
removed", "Port-443 connections".

## Traffic report

At `slim`, GoAccess turns the edge's lines of the last 7 days into one
HTML page. It runs once and leaves nothing running.

1. On your computer, in the repo folder, `./admin.sh`, screen
   Logs, row "Traffic report". It shows the command (`make report`),
   asks `y`, makes the page on the server over SSH, saves it as
   `goaccess.html` in the repo folder and opens it in your browser.
   Or type `make report` yourself.
    - **Expect:** a page with requests per web address, country and
      ASN. Without a browser opener it prints the `file://` address.
    - **If it fails:** `OBSERVABILITY is off`: switch to `slim`
      (above). `no lines from xmpp-megabox-edge-1`: no web visits in
      7 days.

On the server itself, the same row (or `make -s report-html >
/var/tmp/goaccess.html` in `xmpp-megabox`) writes the page to
`/var/tmp/goaccess.html`. Both fetch the DB-IP Lite files first when
they are missing (`make geoip`; at `full` a timer refreshes them
monthly). `goaccess.html` is in `.gitignore`: it holds visitors' IP
addresses.

Port-443 lines, bot-check lines and nginx errors count as failed lines
in the report.

Country and ASN data: IP Geolocation by DB-IP (<https://db-ip.com>),
CC BY 4.0.

## Check

At `slim`, open your front page, then on the server:
`sudo journalctl CONTAINER_NAME=xmpp-megabox-edge-1 --since -5min`
shows a line with your IP address and your browser.

At `full`, Grafana's Web traffic dashboard shows that request, with
your country.

Next: [22. Run your server](22-run-your-server.md).
