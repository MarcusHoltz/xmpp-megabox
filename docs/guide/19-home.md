---
title: "Your own server: VPS or home box"
description: "Use your own Debian 13 server instead of Oracle: a VPS from any company, a box at home with a port forward, or behind CGNAT through a relay."
type: how-to
---

# 19. Your own server: VPS or home box

Starts from: chapter 4 done (Docker and make on your computer) and this
repo on your computer. You do not need Oracle (chapters 1, 2, 5, 6).
Time: about 20 minutes the first time.
Cost: what your server costs.

Covers: the second route to a running server, instead of Oracle. Any
Debian 13 server you can log in to over SSH: a VPS from any company, or
a box at home behind a router. Route: 0, 3, 4, this chapter, then
[7. Install the chat server](07-deploy.md) and 8.

![Three deployment topologies: direct VPS, home port forward, CGNAT relay tunnel](../assets/diagrams/home-relay-topology.svg)

## What the server needs

- Debian 13, a public IPv4 address (or a router that forwards ports to
  it, below), 1 GB RAM for chat only. With `GEO_COUNTRIES`, the
  country list loads only with 2 GB of memory free (chapter 7, "Who
  can connect"). With calls, web and social on, a 2.9 GB server has
  about 1.4 GB free: not enough.
- A user that logs in over SSH and runs `sudo` without a password
  (Ansible stops otherwise).
- A firewall at the VPS company (some have one in their web panel):
  open the ports in the table under "Home, with a port forward", plus
  TCP 22 for SSH.
- `make deploy` sets the box up as on Oracle (chapter 7): SSH
  hardening, a firewall that opens only the chat ports, automatic
  updates with a reboot at 10:00 UTC when one needs it, Docker, and
  the time zone set to UTC (a VPS set to another zone is changed). Use
  a box that has nothing else on it, or know that these change it.

## Steps

**Quickest:** `./admin.sh setup` does steps 1 to 3. In the repo folder
on your computer, run it and enter rows 2 (Domain), 4 (Admin email), 7
(Own server or home box) and 9 (Features: calls and web, as in step 3)
with `e`. After row 7 is saved it makes the deploy key, puts it on the
server (asks for that login's password once) and checks the login.
"What is left" then lists the DNS records to add. Go on with step 4.
By hand instead:

1. In the repo folder on your computer, make the key `make
   deploy` logs in with:

    ```
    mkdir -p deploy/.cache/ssh deploy/.cache/.ssh
    docker compose -f deploy/compose.yaml run --rm -T ansible ssh-keygen -q -t ed25519 -N "" -C xmpp-megabox -f /repo/deploy/.cache/ssh/id_ed25519
    ```

    - **Expect:** no output; `deploy/.cache/ssh/id_ed25519` and
      `id_ed25519.pub` exist.
2. Put the key on the server (`you` and `203.0.113.7` are your
   user and the server's address; it asks for your password once):

    ```
    docker compose -f deploy/compose.yaml run --rm ansible ssh-copy-id -i /repo/deploy/.cache/ssh/id_ed25519.pub -o UserKnownHostsFile=/repo/deploy/.cache/ssh/known_hosts you@203.0.113.7
    ```

    - **Expect:** `Number of key(s) added: 1`, or, when the key is
      there already, `All keys were skipped because they already exist
      on the remote system.`
3. Write `.env` in the repo folder with these lines (your
   values):

    ```
    SERVER_IP=203.0.113.7
    SERVER_SSH=you@203.0.113.7
    DOMAIN=chat.example.com
    ADMIN_EMAIL=you@example.com
    PROFILES=calls,web
    ```

    - `SERVER_IP` is the address people connect to; `SERVER_SSH` is
      how your computer logs in. Without `SERVER_SSH`, `make deploy`
      logs in as `debian@SERVER_IP` (Oracle's image).
    - No domain: `DOMAIN` is the server's address too (chapter 3).
    - Every other key, with what each choice does: `.env.example` in
      the repo folder.
    - With a domain: at the company that runs your domain's DNS, add
      an A record for `DOMAIN` with `SERVER_IP` as its value. Chapter
      7, step 1, adds the other records.
4. A box at home, behind CGNAT, or a Proxmox LXC: read its
   section below first. Then go on with
   [7. Install the chat server](07-deploy.md): its step 1 adds the
   other DNS records, its step 2 runs `make deploy`.
    - **Expect** in chapter 7: the line `==> Checking Oracle ...` does
      not appear (there is no Oracle state in `deploy/`), then the
      `up:` lines.

## Home, with a port forward

A box at home works the same way when your router forwards these ports
from its public address to the box:

| Protocol | Ports |
|---|---|
| TCP | 443, 3478, 5222, 5269, 5349 |
| UDP | 3478, 49152-65535 |

- Not 22: SSH stays inside your home. `SERVER_SSH` names the box's
  address in your home network (for example `you@192.168.1.20`),
  `SERVER_IP` your router's public address.
- Your public address must not change, or the DNS record must follow it.
- Oracle's network is the same shape: the server has a private address
  and Oracle forwards the public one to it. coturn (calls) handles that
  on its own, as on Oracle.

## Share port 443 with your websites

Already run websites on port 443 behind your router? A proxy on
another machine (or on the router) can share the port. It reads the
name each new connection asks for (SNI) and passes the connection on
still encrypted: chat names to this box, every other name to your
websites. Nothing changes on the box: it keeps its own Let's Encrypt
certificate, and Let's Encrypt's check on 443 reaches it the same way.
No self-signed certificate is needed.

| Fact | Value |
|---|---|
| Names that go to the box | `DOMAIN` and every name under it: `chat.example.com` and `*.chat.example.com` |
| `DOMAIN` | A name of its own, such as `chat.example.com`. With `DOMAIN=example.com`, every name under `example.com` goes to the box. No domain (`DOMAIN` is an address): connections to an address carry no name, so the configs below send them to your websites. Turn it around (your websites' names to the websites, everything else to the box); not tested for this guide |
| The proxy must | Pass the connection on without decrypting it (TCP mode, "TLS passthrough") |
| The proxy must not | Decrypt chat names, or send PROXY protocol to the box: the box's port 443 does not accept it |
| Other ports | Forwarded straight to the box, as in the table above: TCP 3478, 5222, 5269, 5349 and UDP 3478, 49152-65535 |
| Where the proxy runs | Another machine or the router. Not on the chat box: its port 443 belongs to `edge` (`compose.yaml`) |
| Behind CGNAT (`RELAY`) | Not covered: the relay passes all of 443 to the box |
| Connections without a name | Never reach the box. Chat apps and other servers send the name |

Behind the proxy, every connection on 443 comes from the proxy's
address:

- The firewall `make deploy` sets up bans an address for 1 hour when it
  opens more than 300 new connections a minute to 443, 5222, 5269 or
  5349 (`deploy/ansible/site.yml`, table `ratelimit`). All of 443 now
  counts as one address: one busy minute closes 443 for everyone for
  an hour. 5222 and 5269 keep working.
- The country filter and the threat blocklist (chapter 7, "Who can
  connect") let private addresses through, so a proxy in your home
  network lets every country in on 443. The other ports stay filtered.
- The logs, the bot check on the front page and the signup page's
  limit (20 requests a minute per address, chapter 11) count everyone
  on 443 as one address.

Steps:

1. On the router, forward TCP 443 to the proxy's machine, and
   the other ports in the table above to the chat box.
2. On the proxy, add one of the configs below. Replace
   `chat.example.com` with your `DOMAIN`, `192.168.1.20` with the chat
   box's address in your home network and, where it appears,
   `127.0.0.1:8443` with where your websites listen.
3. In `.env`, `SERVER_IP` is your router's public address, as
   in "Home, with a port forward". The DNS records (step 3 of "Steps"
   above, and chapter 7, step 1) point at that address.
4. **Check:** on any computer with Docker:

    ```
    docker run --rm alpine/openssl s_client -connect chat.example.com:443 -servername chat.example.com
    ```

    - **Expect:** `subject=CN=chat.example.com` and an `issuer=` line
      that names Let's Encrypt. With one of your websites' names in
      place of both `chat.example.com`: that website's certificate.

| Proxy | How it splits 443 | Tested for this guide | Its docs |
|---|---|---|---|
| nginx | `stream` with `ssl_preread` | 1.30.9 | [ngx_stream_ssl_preread_module](https://nginx.org/en/docs/stream/ngx_stream_ssl_preread_module.html) |
| HAProxy | `mode tcp` with `req.ssl_sni` | 3.0.32 | [req.ssl_sni](https://docs.haproxy.org/3.0/configuration.html#7.3.5-req.ssl_sni) |
| Caddy | Only with the caddy-l4 plugin: `tls sni` | 2.11.9, caddy-l4 0.1.3 | [caddy-l4](https://github.com/mholt/caddy-l4), [listener wrappers](https://github.com/mholt/caddy-l4/blob/master/docs/servers.md) |
| Traefik v3 | TCP router `HostSNI` with `passthrough` | 3.8.1 | [TCP rules](https://doc.traefik.io/traefik/reference/routing-configuration/tcp/routing/rules-and-priority/) |
| Envoy | `tls_inspector`, `filter_chain_match` `server_names`, `tcp_proxy` | not tested | [TLS Inspector](https://www.envoyproxy.io/docs/envoy/latest/configuration/listeners/listener_filters/tls_inspector) |

Each tested config: chat names reached a stand-in chat box with their
ALPN unchanged (`xmpp-client`, `xmpp-server`, `acme-tls/1`), other
names reached the stand-in website, and a quiet chat connection stayed
open for 75 seconds.

### nginx

At the top level of `/etc/nginx/nginx.conf`, not inside `http {}`. On
Debian the `stream` module is the package `libnginx-mod-stream`. Your
HTTPS sites move from `listen 443 ssl;` to `listen 127.0.0.1:8443
ssl;`. `proxy_timeout 24h` keeps quiet chat connections open; nginx's
default closes them after 10 minutes.

```
stream {
    map $ssl_preread_server_name $sni_upstream {
        hostnames;
        .chat.example.com  192.168.1.20:443;
        default            127.0.0.1:8443;
    }
    server {
        listen 443;
        ssl_preread on;
        proxy_pass $sni_upstream;
        proxy_connect_timeout 10s;
        proxy_timeout 24h;
    }
}
```

### HAProxy

In `/etc/haproxy/haproxy.cfg`. Your websites listen on
`127.0.0.1:8443`. The 24-hour timeouts keep quiet chat connections
open.

```
defaults
    mode tcp
    timeout connect 10s
    timeout client 24h
    timeout server 24h

frontend https_in
    bind :443
    tcp-request inspect-delay 5s
    tcp-request content accept if { req.ssl_hello_type 1 }
    use_backend xmpp_megabox if { req.ssl_sni -i chat.example.com } || { req.ssl_sni -i -m end .chat.example.com }
    default_backend websites

backend xmpp_megabox
    server chatbox 192.168.1.20:443

backend websites
    server web 127.0.0.1:8443
```

### Caddy

Plain Caddy cannot pass a connection on without decrypting it; the
[caddy-l4](https://github.com/mholt/caddy-l4) plugin adds that. Its
README: "still in development. Please expect breaking changes." Build
Caddy with it (a `Dockerfile`):

```
FROM caddy:2-builder AS build
RUN xcaddy build --with github.com/mholt/caddy-l4

FROM caddy:2
COPY --from=build /usr/bin/caddy /usr/bin/caddy
```

Then merge this into the global options block (the `{ }` at the top)
of your `Caddyfile`. Your sites stay as they are, on 443:

```
{
	servers :443 {
		listener_wrappers {
			layer4 {
				@xmpp tls sni chat.example.com *.chat.example.com
				route @xmpp {
					proxy 192.168.1.20:443
				}
			}
			tls
		}
	}
}
```

caddy-l4 also has an `xmpp` matcher. It looks for the word `jabber` in
the first bytes of an unencrypted connection, so it never matches on
443, where every connection starts encrypted. Match on the name, as
above.

### Traefik

In a file read by Traefik's file provider. `websecure` is your entry
point on port 443. Your HTTP routers on it keep working. Traefik's
`ALPN()` matcher refuses `acme-tls/1`; match on the name, as below.

```
tcp:
  routers:
    xmpp-megabox:
      entryPoints: [websecure]
      rule: "HostSNI(`chat.example.com`) || HostSNI(`*.chat.example.com`)"
      service: xmpp-megabox
      tls:
        passthrough: true
  services:
    xmpp-megabox:
      loadBalancer:
        servers:
          - address: "192.168.1.20:443"
```

## Home behind CGNAT (no port forward possible)

Your ISP shares one public address between many homes (CGNAT), so no
router forward reaches you. A small VPS, the relay, lends its public
address: it forwards the ports above to your home box through a
WireGuard tunnel that the home box opens. Nothing comes in at home.

- The relay needs Debian 13, a user with `sudo` without a password,
  and the deploy key (steps 1 and 2 above, once for each box). It runs
  no chat server. Docker on it is fine: `make deploy` tells Docker not
  to drop forwarded packets (`ip-forward-no-drop`).
- People connect to the relay's address. Without a domain it is
  `DOMAIN`; with one, the domain's records point at it.
- Your home box sees each sender's own address (calls need it), and
  its answers go back through the tunnel.
- Bandwidth: everything, calls included, passes the relay twice (in and
  out). Check the VPS's transfer cap.

Steps:

1. In `.env`, the relay's address as `SERVER_IP`, the home box
   as `SERVER_SSH`, the relay as `RELAY` (example):

    ```
    SERVER_IP=198.51.100.9
    SERVER_SSH=you@192.168.1.20
    RELAY=you@198.51.100.9
    ```

2. Run `make deploy`.
    - **Expect:** Ansible lists both boxes, then the `up:` lines. The
      tunnel is `xmpp-relay` on both (`sudo wg show xmpp-relay` shows a
      `latest handshake`).
3. To stop using the relay: remove the `RELAY` line, set `SERVER_IP`
   to your own public address, run `make deploy`. The home box takes
   the tunnel down. The relay keeps its rules until it gets a `make
   deploy` of its own.

What the relay does (`deploy/ansible/site.yml`):

- WireGuard on UDP 41820; the tunnel is `10.66.0.1` (relay) and
  `10.66.0.2` (home), MTU 1420.
- TCP 443, 3478, 5222, 5269, 5349 and UDP 3478, 49152-65535 go to
  `10.66.0.2`, the sender's address unchanged. Only calls' own packets
  to other people leave with the relay's address.
- At home, what came in through the tunnel is marked, and the answers
  follow routing table 66 back into it. coturn uses the tunnel's
  address, so calls work only through the relay.
- The country filter, the threat blocklist and the connection limit
  (chapter 7) run on the relay, before it forwards. The home box does
  not need them: its traffic arrives through the tunnel. It still
  fetches the country list, because its 443 check reads it.

## Proxmox LXC

An unprivileged Proxmox LXC with Debian 13 works as the server:
`make deploy`, the certificate, chat over 443 and 5222, federation,
the TURN relay, web chat, and a reboot of the container.

- The container needs `nesting=1` (Docker runs inside it). `keyctl=1`
  is not needed with Docker 29.5.2.
- Size: 2 cores, 4 GiB RAM. Each `GEO_COUNTRIES` or `BLOCKLIST` list
  load needs 2 GiB free, so give it at least 3 GiB with either set.
  Below that the load is refused with
  `REFUSED: MemAvailable ... under 2097152 kB`: the country list
  stops `make deploy` at `Country list load (deadman 120 s)`; the
  blocklist is skipped and `make deploy` goes on.
- Disk: the OS, Docker and images use 3.0 GB of the root disk, plus
  `UPLOAD_TOTAL_GB` for files. A 4 GB root disk leaves almost no room
  for uploads.
- No audit log: a container has no kernel audit, so `make deploy`
  skips auditd there. Audit on the Proxmox host instead.
- Known issue: TURN over TLS direct to port 5349 loses packets on an
  LXC; the same relay through 443 does not. Cause unknown.

## Check

- `make deploy` (chapter 7) ends with the `up:` lines. A second run
  reports `changed=0` (and `ignored=1` on some VPS images, see
  Gotchas).
- Behind a relay: `sudo wg show xmpp-relay` on both boxes shows a
  `latest handshake`.
- After you stop using the relay: the home box's `make deploy` runs
  the task `Tunnel down`.

## Gotchas

- `[ERROR]: Task failed` under `Find files with write-permissions for
  group`, with `File system loop detected; ‘/usr/bin/X11’ is part of
  the same file system loop as ‘/usr/bin’`, then `...ignoring`:
  harmless, `make deploy` goes on. Some Debian images
  link `/usr/bin/X11` back to `/usr/bin`; the hardening role ignores this
  error on purpose. The recap shows `ignored=1`. Oracle's image has no
  such link.
- Debian's own installer has no `systemd-resolved`; the playbook then
  skips the LLMNR restart.
- `docker compose stop` leaves profile services (coturn) running; `docker
  compose --profile calls stop` stops them too.

Next, on a new server: [7. Install the chat server](07-deploy.md).
Otherwise: [20. I2P](20-i2p.md).
