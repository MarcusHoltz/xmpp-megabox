---
title: Idle servers and Pay As You Go
description: How Oracle can take a free server back, and whether to upgrade to Pay As You Go.
type: explanation
---

# 2. Idle servers and Pay As You Go

Starts from: you are signed in to the Oracle Cloud Console (chapter 1).
Time: 5 minutes to read. An upgrade takes Oracle "a day or two".
Cost: reading costs nothing. Pay As You Go: see "Choose" below.

- **Always Free**: the part of Oracle Cloud that stays free with no end
  date, within fixed limits.
- **Free Trial**: the first 30 days of a new account, with credits to
  spend on things outside Always Free.
- **Pay As You Go**: a paid account. Your card is billed only for use
  above the Always Free limits.

## Two ways to lose the server

Both come from Oracle's own pages.

**1. Oracle can take back a server that looks idle.** Oracle's page
"Always Free Resources":

> Idle Always Free compute instances may be reclaimed by Oracle. Oracle
> will deem virtual machine and bare metal compute instances as idle if,
> during a 7-day period, the following are true:
>
> - CPU utilization for the 95th percentile is less than 20%
> - Network utilization is less than 20%
> - Memory utilization is less than 20% (applies to A1 shapes only)

A small chat server spends most of its time waiting, so expect it to
look idle. Oracle's page does not say whether you are warned first or
what happens to the disk. Oracle's warning emails say a Pay As You Go
account is not reclaimed; Oracle's docs do not say so.

**2. The Free Trial ends after 30 days.** This guide's server runs
Debian. Oracle lists only Oracle Linux, Oracle Linux Cloud Developer
and Ubuntu as Always Free images for this server type. Oracle's page
"Free Tier":

> Paid resources that were provisioned with your credits during your
> free trial are reclaimed by Oracle unless you upgrade your account.

Oracle does not say whether it counts a Debian server as such a paid
resource: assume it does. Paid accounts may run any image.

## Choose

| | Stay free | Pay As You Go |
|---|---|---|
| Idle server taken back | can happen | reported not to happen (emails, not docs) |
| End of the 30-day trial | server may be taken back | server stays |
| Card | $1 hold at sign-up (chapter 1) | $100 hold at upgrade, "immediately reversed on the Oracle side"; your bank decides when it clears |
| Bill | none | only use above the Always Free limits |

Your real card can stay out of it: a
[Privacy.com](https://privacy.com) card (US banks only) with a $1
limit covers the $100 Pay As You Go hold and the repeated $1 checks.
You might get an email from Privacy.com when Oracle places the $100
hold on your $1-limit card. It works, though Oracle's FAQ says it does
not accept virtual cards, so it may go against Oracle's terms.

Oracle's page "Always Free Resources": "Oracle doesn't charge for
Always Free resources after you upgrade, and will only charge you for
resource usage above the Always Free limits." The server this guide
builds stays inside those limits: 2 CPU cores (OCPUs), 12 GB memory,
100 GB disk of the free 200 GB, and Oracle includes 10 TB a month of
outgoing data.

Pay As You Go can also help when Oracle has no free server space in
your region (chapter 6, "Out of host capacity").

You can upgrade at any time. To keep a Debian server, upgrade before
the trial ends.

## Steps (Pay As You Go only)

Labels from Oracle's page "Upgrading to a Paid Account".

1. Click the menu icon (top left) > **Billing & Cost
   Management** > **Upgrade and Manage Payment**.
    - **Expect:** the Upgrade page. Under **Subscription Information**,
      **Plan Type** shows **Free Tier**.
    - **If** the page shows only "Your account provisioning is in
      progress. You will be able to access the feature after the
      provisioning is complete.": wait for Oracle's account-ready email,
      then try again. Oracle documents no duration.
    - **If** you cannot open the page: sign in with the user you signed
      up with. Oracle allows the upgrade only for the Administrators
      group.

2. Check the card shown as default payment method. To use
   another card, click **Change Payment Method**.

3. Under **Pay As You Go**, leave the account type at
   **Individual** (or pick **Corporate**), tick the box to agree to the
   terms and conditions, and click **Upgrade your account**.
    - **If** a **Configure tax** dialog opens: fill it in if it applies
      to you, then click **Next**.

4. On **Confirm account upgrade**, click **Upgrade account**.
    - **Expect:** a notice that your account upgrade is in progress.
      Oracle: "The upgrade can take a day or two to complete." A
      confirmation email arrives when it is done.

## Check

You have chosen:

- **Pay As You Go:** the page from step 1 is now titled **Manage
  Payment** and **Plan Type** shows **Pay As You Go** (or the upgrade is
  in progress), or
- **Stay free:** you know Oracle may take the server back, when idle or
  when the trial ends.

Next: [3. Domain name](03-domain.md)
