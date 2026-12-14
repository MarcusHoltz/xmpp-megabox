---
title: "Create the server"
description: The admin menu's Setup screen checks every value, saves it in .env and creates the Oracle server.
type: tutorial
---

# 6. Create the server

Starts from: Docker works (chapter 4) and `~/.oci/config` answers a
read-only call (chapter 5). Your Oracle account is in its Free Trial
(chapter 1).
Time: about 15 minutes, most of it Oracle importing the Debian image.
Cost: nothing on Always Free. Oracle's rule: an image
that is not Always Free-eligible needs "a paid account or a Free Trial
account with available credits". Debian is such an image, so run this
during the trial.

The admin menu's Setup screen holds every value the deploy needs, one
row each, and saves them in `.env` in the repo folder. Row 5, "Oracle
server", creates the server. Each row says what it does and asks before
anything runs, goes out or is saved. Open it again at any time: a value
already set shows as done (dim, with a `✓`).

## What it saves, and where it comes from

| Value | Row | Saved as | Where it comes from | How it is checked |
|---|---|---|---|---|
| Oracle CLI config file | 1 | `OCI_CONFIG` | chapter 5; found at `~/.oci/config` | file exists, inside `~/.oci` |
| Tenancy, user, fingerprint, region, key file | 1 | `OCI_TENANCY`, `OCI_USER`, `OCI_FINGERPRINT`, `OCI_REGION`, `OCI_KEY_FILE` | read from the `[DEFAULT]` profile of that file, not typed | format of each value; `c` asks Oracle `oci iam tenancy get` for your tenancy name |
| SSH password for user `debian` | 3 | `SSH_PASSWORD_HASH` (hash only); `SSH_PASSWORD` if made | typed by you, or Enter to have a 24-character one made | 16 characters or more, typed twice |
| Server IP | 5 | `SERVER_IP` | OpenTofu, once the server exists | SSH login works |
| Availability domain | 5 | `OCI_AD_INDEX` | the one Oracle had room in | |
| Domain | 2 | `DOMAIN` | yours, after you point its A record at the server IP | `c`: its A record resolves to `SERVER_IP` |
| Admin email | 4 | `ADMIN_EMAIL` | yours | looks like an email address |

`.env` is readable only by you and is never committed.

## Steps

1. In a terminal, in the repo folder, run `./admin.sh setup`.
    - **Expect:** the Setup list, with `of 5 required done` at the top.

2. Open row 1, "Oracle account and API key". With the config from
   chapter 5 it shows `✓` and your region; type `e`, then `u`, then `y`
   to copy its values into `.env`.
    - **If** it shows `!` and a reason: the reason names the bad value in
      `~/.oci/config` (chapter 5). `e` also writes the config for you
      from Oracle's "Configuration file preview".

3. Open row 3, "SSH password", type `e`, then a password of 16
   characters or more (twice), or press Enter to have one made. Answer
   `y` to each question: the first time, build the deploy tools image
   (a few minutes, once); then make the hash; then save.
    - **Expect:** a made one is saved in `.env` as `SSH_PASSWORD`; read
      it with `grep SSH_PASSWORD= .env`.
    - SSH (port 22) is open to any address, because home internet
      addresses change. fail2ban on the server blocks addresses that keep
      failing to log in.

4. Open row 5, "Oracle server setup", type `e`. Answer `y` to each
   part as it is named: the SSH key,
   the Debian 13 image (about 340 MB, once; its SHA512 checksum is
   checked) and `tofu init`.
    - **If** `Row 1 first` or `Row 3 first`: do that row, then this one.
    - **If** `.env OCI_... not as in ~/.oci/config`: row 1, `e`, `u`.

5. Read the list of what will be created, type `yes`, press
   Enter.
    - **Expect:** OpenTofu creates a private bucket with the Debian
      image, imports it, creates the network and one A1 server (2 OCPU,
      12 GB RAM, 100 GB disk). This takes about 10 minutes.
    - **If** `Oracle: out of A1 capacity there`: see "Out of host
      capacity" below. Leave it running.

6. **Expect:** `Created. Saved in .env: OCI_AD_INDEX=0, SERVER_IP=203.0.113.10`
   (yours differ), then `Server up: Debian 13.x aarch64`.

7. At the company that runs your domain's DNS, create an **A
   record** for your chat domain (for example `chat.example.com`) with
   the server IP as its value.

8. Open row 2, "Domain", type `e`, your domain, `y`.
   After a few minutes, open it again and type `c`, then `y`.
    - **Expect:** `chat.example.com points at 203.0.113.10.`
    - **If** `points at ..., not 203.0.113.10` or `No A record`: the
      record is wrong or not visible yet. Fix it or wait, and check
      again.
    - **If** it still names the old address although your DNS company's
      page shows the new one: your router or VPN can keep the old
      answer longer than the record's lifetime. Wait, and check again.
    - **No domain** (chapter 3): skip step 7 and type the server IP
      instead of a domain. **Expect:** the save list also shows
      `PROFILES=calls,web`.

9. Open row 4, "Admin email", type `e`, your email, `y`.
    - **Expect:** the top line reads `5 of 5 required done`.

## Out of host capacity

Oracle's answer is `500-InternalError, Out of host capacity`. It is not
your quota and not caused by anything you made or deleted before: it
means Oracle has no free A1 hosts in your home region at that moment.

Oracle's Free Tier FAQ: "An "out of host capacity"
error indicates a temporary lack of Always Free shapes in your home
region. Oracle is working to provide more capacity, though it might take
several days before additional capacity is available in your home
region. If your home region has multiple availability domains, try
creating the instance in a different availability domain. If that
doesn't work, wait a while, and then try to launch the instance again."

Oracle's "Always Free Resources" page adds: "You can
also choose to upgrade your account to Pay as You Go or another Paid
account type, which gives you access to more types of Compute resources.
Remember that Oracle doesn't charge for Always Free resources after you
upgrade, and will only charge you for resource usage above the Always
Free limits."

What row 5 does and what you can do:

1. **Retry (automatic).** Row 5 tries every availability domain in
   your home region, waits 5 minutes, and repeats until Oracle has room.
   Every attempt is logged with its time in
   `deploy/.cache/capacity.log`. Ctrl+C stops it and the menu comes
   back; row 5, `e` again continues where it stopped (the image and
   network already exist).
2. **Upgrade to Pay As You Go** (Oracle's third option, above). Oracle's
   page "Upgrading to a Paid Account": Billing & Cost
   Management, Upgrade and Manage Payment; your card is "authorized for
   $100 USD ... at the time of the upgrade", and the authorization is
   "immediately reversed on the Oracle side" (your bank decides when it
   clears). In the Console: menu icon (top left) > Billing & Cost
   Management > Upgrade and Manage Payment. On a brand-new account that
   page may show only: "Your account provisioning is in progress. You
   will be able to access the feature after the provisioning is
   complete." Oracle documents no
   duration. Oracle does not document faster A1 capacity for paid
   accounts. Users report it: an r/oraclecloud thread on this error
   says Pay As You Go accounts "receive priority
   for launching instances", and one user's launch worked right after
   Oracle's upgrade-complete email, 1-2 hours after upgrading, not
   before. The same thread advises setting budget alerts. Chapter 2
   covers what Pay As You Go costs you.
3. **Not an option: a second account in another region.** Oracle's
   sign-up page: "One Oracle Cloud Free Trial or Always Free account is
   permitted per person." The home region cannot be changed after sign-up
   (chapter 1, step 11).

**If** your account is brand new and every attempt answers `Out of
host capacity`: wait for Oracle's account-ready email, then open row 5
and type `e` again.

## Files it makes

- `.env`: the values above.
- `deploy/.cache/ssh/id_ed25519`: an SSH key for the server (login user
  `debian`), besides the password.
- `deploy/terraform.tfstate`: OpenTofu's record of what exists on
  Oracle. Keep it; it is how the server is changed or removed later.
  With it, row 5 finds the server instead of making another one.
- `deploy/.cache/images/`: the Debian image download.

## Check

`./admin.sh setup` shows `5 of 5 required done`, row 5 shows `✓` and
the server IP, and row 5 `c` (then `y`) prints `Server up: Debian 13.x
aarch64`.

Next: [7. Install the chat server](07-deploy.md).
