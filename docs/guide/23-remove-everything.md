---
title: Remove everything
description: Remove the Oracle server and everything Setup created on Oracle.
type: how-to
---

# 23. Remove everything

Starts from: Setup made the Oracle server (chapter 6) and you want the server
gone.
Time: a few minutes.
Cost: nothing.

This removes what Setup created on your Oracle account: the
server, its network, the Debian image and the private bucket that held it.
It does not close your Oracle account, and it does not touch your domain's
DNS.

Your own server (chapter 19): nothing here applies, Setup made nothing
at a provider. `make deploy` changed that box (SSH hardening, firewall,
Docker, time zone): delete the server at the company that rents it, or
reinstall Debian on it. Then do step 4 below for the DNS records (your
A record is the one from chapter 19, step 3).

Needs the files Setup left behind: `deploy/terraform.tfstate`
(OpenTofu's record of what exists), `.env`, and the same `~/.oci/config`
and key that created the server. Without the state file, OpenTofu does not
know what to remove, and you remove each item by hand in the Oracle
console.

## Steps

1. In a terminal, in the repo folder, run
   `export DEPLOY_UID=$(id -u) DEPLOY_GID=$(id -g)`.
    - **Expect:** no output.

2. Run
   `docker compose --env-file .env -f deploy/compose.yaml run --rm runner tofu destroy`.
    - **Expect:** a list of resources marked `will be destroyed`, then
      `Do you really want to destroy all resources?`.
    - **If not:** `network deploy_default ... does not exist`: run
      `docker compose -f deploy/compose.yaml down`, then step 2 again.
    - **If not:** an error naming the key or the tenancy: `~/.oci/config`
      is not the account that made the server. Put that config back.

3. Type `yes`, press Enter.
    - **Expect:** `Destroy complete!` after a few minutes.

4. At the company that runs your domain's DNS, delete the records
   you made: the A record from chapter 6, step 7; the wildcard A record
   and the five SRV records from chapter 7, step 1; and, if you did
   chapter 11, the records from its step 2 (the `forward-email-site-verification`
   TXT, the SPF TXT, the DKIM record, the `_dmarc` TXT and the `fe-bounces`
   CNAME).

## Check

In the Oracle console, **Compute > Instances** lists no instance named
`xmpp-megabox`, except one with the state **Terminated**, which Oracle
keeps in the list for a while. Your Oracle account stays open. Closing it is done in the
Oracle console and is not covered here.
