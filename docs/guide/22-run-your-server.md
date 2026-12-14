---
title: Run your server
description: The admin menu on the server, admin.sh, for accounts, sessions, group chats, invites, status, logs and problems.
type: how-to
---

# 22. Run your server

Starts from: `make deploy` ends without an error (chapter 7).
Time: a minute per task.
Cost: nothing.

Covers: the day-to-day admin tasks from one menu on the server:
walks through the usual problems, accounts, who is online, group chats,
invite links, status and self-checks. The menu runs Prosody's own
commands (`prosodyctl` and `prosodyctl shell`) and prints each one
before it runs it, so you learn them as you go.

## Start the menu

1. Log in to the server (chapter 8, step 1), then:

    ```
    cd xmpp-megabox && ./admin.sh
    ```

    - **Expect:** a bar with `Prosody admin`, your domain, a green
      `● running` and the Prosody version; under it `type to search
      all`, a `search:` line and the first screen's rows: "Something is
      wrong", "Accounts", "Sessions and other servers", "Group chats",
      "Invites", "Server", "Circles", "Setup", "How this menu works". On
      the right, the help pane for the row under the cursor.
2. Type what you want to do, for example `disable`, then press
   Enter.
    - **Expect:** the list shows matching rows from every screen, with
      their screen in front ("Accounts › Disable an account"), best
      match first. Enter runs it.
    - **Expect:** the row's name, its questions, then a cyan line
      starting with `$ prosodyctl`, the command it runs, then Prosody's
      answer, mostly a green line starting with `OK:`. `Press Enter to
      go back.` returns to the list.

| Key | What it does |
|---|---|
| a word | searches every row of every screen, hidden words included |
| arrows, Enter | move, run the row (a row ending in `›` opens a screen) |
| Esc | back one screen; on the first screen it quits |
| Ctrl+/ | hides or shows the help pane |
| Ctrl+C | stops a row (at a question too); the menu comes back |

The search also knows words that are not shown: each row has hidden
search words, such as the error an app shows. `not-authorized` finds
"Someone cannot log in"; `ban` finds "Disable an account". The help pane
lists them under `Also found by`.

The help pane says what the row asks, the commands it runs (`Runs:`),
what it changes (`Changes:`) and what to do when it fails. A red `!` in
front of a row means it asks first and is hard to undo: you type `yes`
(for a delete, the address again) before it runs. A narrow terminal
puts the help pane under the list.

A name without `@` means an account on your domain: `alice` is
`alice@chat.example.com`. A group chat name without `@` is on
`conference.chat.example.com`.

Without fzf (`make deploy` installs it) or through a pipe, the menu
prints numbered lines instead: a number runs a row, a word searches,
`?3` shows row 3's help, `0` goes back and `q` quits. `./admin.sh
--help` lists the keys; `NO_COLOR=1 ./admin.sh` turns colour off.

## Setup

The same menu's Setup screen (chapter 00, "The file `.env`") enters the
values `make deploy` needs. Run it on your computer before deploy; on
the server it changes features and bridges, then `make deploy` applies
them. With no `DOMAIN` in `.env`, `./admin.sh` starts there. After
changing the domain, go back to the menu: it starts again so every row
uses the new name.

## Something is wrong

Start here when someone reports a problem. Each walk asks for one
thing, runs the checks in order and says what each answer means.

| Walk | What it checks, then offers |
|---|---|
| Someone cannot log in | does the account exist, is it disabled, when was it last online, is it online now; what `not-authorized` and "Account disabled" mean; then offers to enable it, or a password reset link |
| A phone or laptop was lost or stolen | the account's apps; then offers a new password, which signs out every app at once |
| Messages to another server do not arrive | pings the other server and shows the connections to it; what `remote-server-not-found` and `remote-server-timeout` mean |
| Someone cannot join a group chat | who is in the room, its owners, admins, members and banned people; what `forbidden`, `registration-required` and the other errors mean |
| An account I do not know appeared | every account and every invite not used yet; then where to disable, delete or revoke |
| The server is down or apps cannot connect | the container, Prosody, its recent errors, how many apps are connected |
| Certificate or TLS warnings in an app | Prosody's certificate check and the certs service's last lines |

The lost-device walk sets a new password: an app that signs in with
the password logs straight back in after a revoke. Only a new password
locks it out.

## The rows

| Screen | Row | What it does |
|---|---|---|
| Accounts | List accounts | every account on your domain |
| | Add an account | asks for a name and a password (twice, not shown); refuses a name that was deleted before; then a circle (Enter: `default`, `-`: none) |
| | Invite link for a new account | a link that makes one account; valid one week, works once (chapter 11); asks which circle the account joins (Enter: `default`, `-`: none) |
| | Password reset link | a link for one account to set a new password; valid one day |
| | ! Set a new password | sets it now (twice, not shown); every app of the account is signed out |
| | ! Disable an account | signs the account out at once and stops it logging in |
| | Enable an account | lets a disabled account log in again |
| | List disabled accounts | the accounts that cannot log in |
| | List signup accounts | made on the signup page or by open signup (chapter 11, "Signups chat") |
| | ! Show or set a role | `prosody:member` (a normal account) or another role; Prosody's `help roles` lists them |
| | Last activity of an account | when it was last online |
| | Accounts inactive for 30 days | accounts not online in 30 days |
| | Devices of an account | each app that signed in: its ID, first and last seen, password or token |
| | ! Revoke a device | ends one app's token; an app that uses the password logs back in |
| | ! Delete an account | after you type the address again: the account and all its data, for good |
| Sessions and other servers | Who is online | how many apps are connected, then one line per app: address, role, IP version, status, security |
| | ! Sign out a user | closes every connection of an account |
| | Connections to other servers | each link to another server, its direction and security |
| | Ping another server | does it answer this server |
| Group chats | List group chats | every group chat on the server |
| | Who is in a group chat | the people in it now |
| | Members of a group chat | owners, admins, members and banned people |
| | Post to the signups chat | one line to everyone in it, from the chat's address, no name (chapter 11, "Signups chat") |
| | Kick from the signups chat | out now on every device; back at the next login |
| | ! Ban from the signups chat | out now and cannot join again |
| | Unban from the signups chat | undoes the ban |
| | Topic of the signups chat | Enter keeps it, `-` removes it; set by the chat, no name |
| Invites | Pending invites | invite links not used yet, with their tokens |
| | New invite link | the same as the Accounts row, circle question too |
| | ! Revoke an invite | asks for a token from "Pending invites"; refuses one that is not pending (Prosody's `invite delete` answers `OK` for any token) |
| Server | Status | running, version, uptime, memory |
| | Containers | every container and its state; stopped ones (switched off in `.env`) listed apart, the ones not up or not healthy listed again at the end; at `OBSERVABILITY=full` also the monthly geo timer and how its last run ended |
| | Self-checks | Prosody's checks of its config, DNS and certificate, then the lines that are expected on this stack |
| | ! Check from outside | asks observe.jabber.network to connect (see below) |
| | Recent errors | Prosody's last 50 log lines; at `OBSERVABILITY=off` it logs errors only, so `No lines` is good; at `slim` or `full` also its `info` lines |
| | Open the Prosody shell | Prosody's own console, for everything else (`help` lists it; quit with `Ctrl+D`) |
| | Authentik admin (SSH tunnel) | prints the `ssh -L` command for your computer and the addresses to open (chapter 11) |
| Logs | Container log | asks for a service and how far back (Enter: today); the last 200 lines from the journal, including those from before the last recreate (chapter 16) |
| | Follow a container live | asks for a service; its last 20 lines, then each new one as it comes (`docker compose logs -f`); `Ctrl+C` stops |
| | Logins to the server | SSH logins and `sudo` since midnight, the last 200 |
| | fail2ban log | the last 50 lines of `/var/log/fail2ban.log`; Ban and Unban lines name the address |
| | Failed chat logins | Prosody's failed logins (account, IP) and `Too many failed logins` lines, from a time you give; over 443, Tor and I2P the IP is the edge's (`slim` or `full`) |
| | Accounts created or removed | `User account created`, `Created new account` and `User removed their account` lines, from a time you give; accounts made with admin.sh write none (`slim` or `full`) |
| | Port-443 connections | the edge's line per 443 connection: IP, name asked for, ALPN, where it went, bytes, seconds, from a time you give (`slim` or `full`) |
| | Traffic report | shows `make report`, asks `y`, then makes the GoAccess page of the edge's last 7 days on the server and opens it in your browser; run it on your computer, in the repo folder. On the server it writes `/var/tmp/goaccess.html` (`OBSERVABILITY` `slim` or `full`, chapter 16) |
| | Geo and blocklist refreshes | next and last run of the daily country list and blocklist timers, then their last 50 log lines (the commands below) |
| | Log disk use | the journal's size and cap; then, when they exist, `data/victorialogs`, `data/victoriametrics`, `data/fluent-bit` and `data/grafana` beside their caps; then the free disk |
| | Refresh geo files now | `make geoip`: this month's DB-IP country and network files; restarts `fluent-bit` when it runs |
| | Grafana (SSH tunnel) | prints the `ssh -L 3000` command for your computer, the address to open and where the admin password is (`OBSERVABILITY=full`, chapter 16) |
| | ! Grafana password back to the file | after you type `yes`: sets Grafana's admin password to the one in `data/grafana-secret/admin_pass` again (Grafana reads the file only on its first start) |
| Circles | List circles | each circle's id, name and number of members |
| | Members of a circle | one address per line |
| | New circle | a name (fixed, shown in apps) and an id (`a-z`, `0-9`, `-`); makes its group chat |
| | ! Delete a circle | shows the members, then after you type the id again: the circle and its chat; contacts stay |
| | Add an account to a circle | it and every member become contacts; the chat goes into its bookmarks |
| | ! Remove an account from a circle | it leaves the circle and the chat; contacts stay |
| | ! Add every account to a circle | lists the accounts not yet in it (bridge bots too), then asks |
| | Topic of a circle's chat | shows the chat's topic, then sets a new one (Enter keeps it, `-` removes it); the only way to change it, no app can (chapter 11) |

The outside check (`prosodyctl check connectivity`) asks a service run
by someone else, observe.jabber.network, to connect to your server. It
runs only if you type `yes`.

## Country filter, blocklist and blocks

What they do: chapter 7, "Who can connect". These commands run on the
server (log in as in chapter 8, step 1), not in the menu.

Country filter:

- `sudo geo-load status`: the countries (`codes=`), the number of
  ranges, the last good refresh (`last_good_refresh=`, seconds since
  1970), the live generation and its ranges, and each drop rule with
  its counter.
- `sudo geo-load off`: no country filter on 5222, 5269, 3478, 5349
  and UDP 49152-65535, at once (`OFF: table inet geo deleted`). 443
  keeps the list. It comes back with the next `make deploy` or restart
  (the server restarts at 10:00 UTC after some updates), or now with
  `sudo geo-load load`.
- For good, 443 included: take `GEO_COUNTRIES` out of `.env` and run
  `make deploy`.

Threat blocklist:

- `sudo xmpp-blocklist-load status`: entries, addresses covered, the
  sources with their counts, the Tor exits taken out, the live
  generation (`live_generation=a` or `b`).
- Is an address on it? With the live generation's letter (here `a`):

    ```
    sudo nft get element inet block single_a '{ 203.0.113.7 }'
    sudo nft get element inet block range_a '{ 203.0.113.7 }'
    ```

    The entry that holds it is printed, for example `elements = {
    203.0.113.6/31 }`. Not on it: `Error: Could not process rule: No
    such file or directory`.
- Lift one entry, typed as `get` printed it:
  `sudo nft delete element inet block range_a '{ 203.0.113.6/31 }'`
  (`single_a` for a single address). The next daily refresh puts it
  back if a source still lists it.
- `sudo xmpp-blocklist-load off`: no blocklist until the next `make
  deploy` or restart, or now with `sudo xmpp-blocklist-load load`. For
  good: `BLOCKLIST=off` in `.env`, then `make deploy`.

Connection limit:

- `sudo nft list set inet ratelimit ban4`: the blocked addresses, each
  with the time left (`expires 58m58s`).
- Lift one: `sudo nft delete element inet ratelimit ban4 '{
  203.0.113.7 }'`.

Wrong passwords: nothing to lift; the address may try again after 30
seconds.

Daily refreshes and their log:

- `systemctl list-timers geo-refresh.timer
  xmpp-blocklist-refresh.timer`: the next and last run (02:47 and
  03:17 UTC).
- `sudo journalctl -t geo-load -t geo-refresh -t xmpp-blocklist-load
  -t xmpp-blocklist-refresh`: each load (`COMMITTED generation a:
  40635 entries, ...`) and each refused refresh with its reason. No
  good refresh for 3 days adds a line `last good refresh ... h ago
  (over 72 h)`; the last good list stays loaded.

Container logs (kept for `RETENTION`, then deleted):

- `cd xmpp-megabox && docker compose logs --tail 50 <service>`: the
  current container's recent lines.
- `sudo journalctl CONTAINER_NAME=xmpp-megabox-<service>-1 --since
  today`: the same lines from the journal, including those from before
  the container was last recreated.
- `sudo journalctl -t sshd-session -t sshd -t sudo --since today`: the
  host's logs, logins to the server and `sudo`. fail2ban writes to
  `/var/log/fail2ban.log` instead.
- Traffic report at `OBSERVABILITY=slim` (GoAccess): chapter 16,
  [Traffic report](16-logs.md#traffic-report).
- `./admin.sh`, screen Logs, runs the container, login and fail2ban
  reads above and the traffic report.

## What Self-checks prints on this stack

`check config` ends `All checks passed, congratulations!`, with a
suggestion to rename `chat.example.com` to `example.com`; that is a
suggestion, not a problem. `check dns` and `check certs` end `Problems
found, see above.` on a working server. These
lines are expected (Prosody's `util/prosodyctl/check.lua`):

- `Host ... does not seem to resolve to this server (IPv6)`: the
  server has no IPv6 address and DNS has no AAAA record.
  The check counts IPv6 as on unless the config turns it off.
- `SRV target ... contains unknown Direct TLS client port: 443` (and
  `server port`): the SRV records point at 443, where the `edge`
  service (chapter 7) hands the connection to Prosody's ports 5223 and
  5270. Prosody does not know about the `edge`.
- `No _xmpps-server SRV record found for <component>, but it looks like
  you need one.`, then `Only some targets ... appear to resolve to this
  server.`: Prosody asks for that record for every component once
  Direct TLS between servers is on. The record is optional.
- `Not valid for server-to-server connections to <bridge>.`: the
  certificate has no name for the bridges (`discord.`, `signal.` ...).
  Bridges serve the accounts on this server; other servers do not need
  to reach them.

Any other line in these checks is a real problem.

Disable, password change and delete each sign the account out at once
(the app gets "Account disabled", "Password changed" or "Account
deleted").

## Deleted names

A deleted account's name is kept in a list (Prosody's `mod_tombstones`),
so nobody can sign up later with that name and pose as that person.
Two things the menu handles for you:

- An admin's `prosodyctl adduser` does not check that list. It makes the
  account, but people who had it as a contact get "gone" from it. "Add an
  account" checks the list first and refuses such a name.
- Prosody keeps an old answer for a while: right after a delete,
  sign-up with an invite can still take the name, until Prosody
  restarts. "Delete an account" reloads that part of Prosody right after
  the delete (`module reload tombstones`), which ends it. Nobody is
  signed out.

If you delete with `prosodyctl deluser` yourself, run the same reload
after it:

```
docker compose exec prosody prosodyctl shell module reload tombstones chat.example.com
```

## Check

On the server, `./admin.sh` opens the menu, and "List accounts" shows
the accounts from chapter 8.

Next: [23. Remove everything](23-remove-everything.md), only when you
want the server gone.
