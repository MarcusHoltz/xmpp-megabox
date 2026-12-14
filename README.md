<h1 align="center">xmpp-megabox</h1>

<p align="center">
  <strong>Your own XMPP chat server, deployed with one command.</strong><br>
  Chat, files, calls, blogs and bridges on Oracle Cloud's free tier or any Debian 13 box.
</p>


---


<p align="center">
  <picture><img src="https://raw.githubusercontent.com/MarcusHoltz/marcusholtz.github.io/refs/heads/main/assets/img/header/header--xmpp--message-server-setup.jpg" alt="xmpp-megabox header banner: XMPP message server setup"></picture>
</p>

<p align="center">
  <a href="https://github.com/MarcusHoltz/xmpp-megabox/actions/workflows/check.yml"><img src="https://github.com/MarcusHoltz/xmpp-megabox/actions/workflows/check.yml/badge.svg" alt="Check"></a>
  <img src="https://img.shields.io/badge/Prosody-latest-1d99f3" alt="Prosody latest">
  <img src="https://img.shields.io/badge/runs%20on-Oracle%20Always%20Free%20%7C%20Debian%2013-blue" alt="Runs on Oracle Always Free or Debian 13">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License: MIT">
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#requirements">Requirements</a> ·
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#guide">Guide</a>
</p>


---


## Overview

A chat server for you and the people you invite. Your address looks like
`you@chat.example.com`, and you can talk to people on any other XMPP
server.

- Contacts, group chats, history on every device, OMEMO encryption
- Files and pictures, voice and video calls, push to phones
- Invite links, or a signup page with CAPTCHA and email check
- Web chat in the browser (Converse.js), blogs and communities (Movim)
- Everything also on port 443, for networks that block the chat ports
- Optional: Tor and I2P addresses, bridges to Signal, WhatsApp,
  Telegram, Discord, Matrix, Mattermost, Steam and IRC
- Encrypted backups, automatic security and container updates
- Firewall with an optional country filter and threat blocklist

Built on Prosody, nginx, coturn, Movim, Converse.js and slidge. Your
computer runs everything through Docker: OpenTofu makes the Oracle
server, Ansible hardens it, Docker Compose runs the chat stack on it.

Only want chat and invites? [Snikket](https://snikket.org) is simpler.
Pick this one if you also want web chat in the browser, blogs, bridges
to other chat apps, or chat that works on networks that block
everything but web traffic.


* * *


## Requirements

- **A computer with bash, git, make and Docker.** Linux, or Windows with
  WSL. macOS is not covered.
- **A server:**
  - an Oracle Cloud account (Always Free; the sign-up needs a credit or
    debit card), or
  - any Debian 13 server with SSH and `sudo` (guide chapter 19).
    A Proxmox unprivileged LXC works with `nesting=1`; it has no audit
    log (auditd is skipped in containers). Known issue there: TURN over
    TLS direct to 5349 loses packets (cause unknown); through 443 it
    works. Details:
    [chapter 19](docs/guide/19-home.md#proxmox-lxc).
    Port 443 already used by your websites: a proxy in front passes
    the chat names through (nginx, HAProxy, Caddy or Traefik):
    [chapter 19](docs/guide/19-home.md#share-port-443-with-your-websites).
- **Server size:** 2 cores, 4 GiB RAM with
  `PROFILES=calls,web,social` and `SIGNUP=invite` (the stack uses about
  530 MiB). `SIGNUP=gated` adds about 870 MiB (guide chapter 11),
  `OBSERVABILITY=full` about 650 MB (guide chapter 16). Disk 3 GB plus
  `UPLOAD_TOTAL_GB` (default 50). With `GEO_COUNTRIES` or `BLOCKLIST`
  set, each list load needs 2 GiB free RAM. On a 1 GiB server the
  country list stops `make deploy`; the blocklist is skipped.
- **A domain name** (recommended), or a server address that never
  changes.
  - Best: the domain itself (`you@example.com`). Its A record must
    point at this server, so nothing else can live on `example.com`.
  - Otherwise a name under it (`you@chat.example.com`), kept for good.
    Pros and cons: [chapter 3](docs/guide/03-domain.md).
- **Signup page with a gate** (`SIGNUP=gated`, optional): an email
  provider with SMTP on port 465 whose login is the sending address,
  and Cloudflare Turnstile or Cap on your own server:
  [chapter 11](docs/guide/11-invites.md).

> [!NOTE]
> [Before you start](docs/guide/00-secrets.md) lists every account, key
> and password the setup asks for, and where to get each one.


* * *


## Install

```bash
git clone https://github.com/MarcusHoltz/xmpp-megabox.git
cd xmpp-megabox
```

Then pick a route. Both end with `make deploy`.

- **Your own Debian 13 server** (a VPS from any company; fewest steps,
  about 20 minutes): [chapter 19](docs/guide/19-home.md).
  `./admin.sh setup`, rows Domain, Admin email and Own server (it makes
  the deploy key and puts it on the server), then `make deploy`.
- **Oracle Cloud Always Free** (no monthly bill; needs an Oracle
  account and a card, [chapters 1 to 7](docs/guide/01-oracle-account.md)):

  ```bash
  ./admin.sh setup
  make deploy
  ```

  `./admin.sh setup` asks for your Oracle API key, domain, SSH
  password and email, saves them in `.env` and makes the Oracle
  server. Password SSH login is on for user `debian` (port 22 open).

Then, on either route:

- Before `make deploy`, add the DNS records from
  [chapter 7](docs/guide/07-deploy.md) (not needed without a domain).
- `make deploy` hardens the server, installs Docker, gets the
  certificate and starts chat. It ends with `up:` lines, one per
  service.
- First chat on your phone: [chapter 8](docs/guide/08-apps.md).
- Every setting, what each choice does, and its default:
  [`.env.example`](.env.example). Change `.env`, then run
  `make deploy` again. Each run rebuilds Prosody with the newest
  packages and restarts it; apps reconnect on their own.

> [!IMPORTANT]
> `.env` holds your settings, passwords and the backup key. It is in
> `.gitignore`. Keep a copy off your computer.


* * *


## Usage

On your computer, in the repo folder:

| Command | What it does |
|---|---|
| `make deploy` | Set up or update the server |
| `make oracle` | Apply Oracle-side changes after an update of this repo |
| `make backup` | Encrypted backup into `backups/` |
| `make restore BACKUP=backups/<file>.tar.age` | Put a backup back |
| `make pack` | Copy the whole server into `backups/`, to move it |
| `make unpack PACK=backups/<file>.tar` | Put a pack on a new server |
| `make report` | Traffic report (GoAccess, `slim`/`full`) into `goaccess.html` |

On the server, in `~/xmpp-megabox`:

| Command | What it does |
|---|---|
| `./admin.sh` | Menu: accounts, devices, group chats, invites, circles, logs |
| `make invite` | One invite link |

The everyday jobs (invite, reset a password, lost phone, remove
someone, backups) on one printable page:
[Helper cheat sheet](docs/guide/helper-cheat-sheet.md).

Who can make an account, the logging level and every other setting:
`.env`, then `make deploy`. Each setting is in the guide.

A chat message for each new account (links only members should see,
like a voice server): `./admin.sh setup`, row "Welcome message", then
`make deploy`.
[Welcome message for new accounts](docs/guide/11-invites.md#welcome-message-for-new-accounts).

With `SIGNUP=gated` or `open`, people who sign up on their own join a
chat you own, "Signups", and carry the role `signup`.
[Signups chat](docs/guide/11-invites.md#signups-chat-people-who-signed-up-on-their-own).


* * *


## Guide

Step by step, with what to type and what you should see:
[Start here](docs/index.md).

| Get started | Features | Advanced | Run your server |
|---|---|---|---|
| [Before you start](docs/guide/00-secrets.md) | [Other servers](docs/guide/09-federation.md) | [Logs](docs/guide/16-logs.md) | [Helper cheat sheet](docs/guide/helper-cheat-sheet.md) |
| [1. Oracle account](docs/guide/01-oracle-account.md) | [Groups and files](docs/guide/10-groups.md) | [Tor](docs/guide/17-tor.md) | [Run your server](docs/guide/22-run-your-server.md) |
| [2. Oracle idle servers](docs/guide/02-idle-reclamation.md) | [Calls](docs/guide/12-calls.md) | [I2P](docs/guide/20-i2p.md) | [Remove everything](docs/guide/23-remove-everything.md) |
| [3. Domain name](docs/guide/03-domain.md) | [Port 443 and the browser](docs/guide/13-any-network.md) | [Bridges](docs/guide/21-bridges.md) |  |
| [4. Desktop tools](docs/guide/04-desktop-tools.md) | [Blog and communities](docs/guide/14-blogs.md) |  |  |
| [5. Oracle API key](docs/guide/05-oci-api-key.md) | [Group calls](docs/guide/15-group-calls.md) |  |  |
| [6. Create the Oracle server](docs/guide/06-create-server.md) |  |  |  |
| [Or: your own server (VPS or home)](docs/guide/19-home.md) |  |  |  |
| [7. make deploy](docs/guide/07-deploy.md) |  |  |  |
| [8. First chat](docs/guide/08-apps.md) |  |  |  |
| [Invites](docs/guide/11-invites.md) |  |  |  |
| [Backups and updates](docs/guide/18-backups.md) |  |  |  |

### Guide website

Preview on your computer, at `http://127.0.0.1:8018`:

```bash
cd docs/website && docker compose up serve
```

Publishing to GitHub Pages or GitLab Pages is a manual button on both;
steps are in the comments at the top of `.github/workflows/docs.yml`
and `.gitlab-ci.yml`.


* * *


## Layout

| Path | What it holds |
|---|---|
| `compose.yaml` | The chat stack, run on the server |
| `Makefile`, `admin.sh` | Commands for your computer and the server |
| `services/` | One folder per container: its config and, if built here, its Dockerfile |
| `deploy/` | Makes and hardens the server: OpenTofu, Ansible, the deploy tools image |
| `docs/` | The guide and its website |
| `data/` | Made on the server at first start: accounts, messages, certificates (not in git) |

`services/`:

| Folder | Container |
|---|---|
| `prosody/` | Chat server (image, config, modules, certificate renewal) |
| `edge/` | nginx on port 443: routes chat, web chat, uploads and signup; front page (behind Anubis) |
| `anubis/` | Front page bot check: policy file |
| `coturn/` | Calls (TURN) |
| `signup/` | Signup page flow (Authentik blueprint) |
| `tor/` | Tor address (image, `torrc`) |
| `biboumi/` | IRC bridge image |
| `matterbridge/` | Mirrored room example config (copy it to `matterbridge.toml` next to `.env`) |
| `fluent-bit/` | Log shipping to VictoriaLogs (`OBSERVABILITY=full`) |
| `victoriametrics/` | Metrics scrape targets (`OBSERVABILITY=full`) |
| `grafana/` | Dashboards and data sources (`OBSERVABILITY=full`) |


* * *


## License

[MIT](LICENSE). XMPP logo by the XMPP Standards Foundation, MIT license.
Fonts Exo 2, Merriweather, Funnel Display and Hanken Grotesk, SIL Open
Font License 1.1.
