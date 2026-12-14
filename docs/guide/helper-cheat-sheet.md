---
title: Helper cheat sheet
description: "One page for the person who runs the server: the everyday jobs and where each one is in ./admin.sh."
type: reference
---

# Helper cheat sheet

For the person who runs the server. Print it, keep it next to the
computer that has the repo folder.

## Open the menu

On your computer, in the repo folder:

```
ssh -i deploy/.cache/ssh/id_ed25519 debian@203.0.113.10
cd xmpp-megabox && ./admin.sh
```

- Use your server's address. Not on Oracle: the login from
  `SERVER_SSH` in `.env` instead of `debian@...` (chapter 8, step 1).
- In the menu, type to search, Enter to open, Esc to go back.
  "How this menu works" lists the keys.

## Everyday jobs

| Someone... | In `./admin.sh` | What happens |
|---|---|---|
| wants to join | Invites > New invite link | A link for one new account. Works once, for one week. Send it privately. |
| forgot their password | Accounts > Password reset link | A link to set a new password, valid one day. The old one works until the link is used. |
| lost a phone or laptop | Something is wrong > A phone or laptop was lost or stolen | Sets a new password, so the lost device is signed out for good. Give them the new password or a reset link. |
| cannot log in | Something is wrong > Someone cannot log in | Checks the account, then offers the fix. |
| should leave for now | Accounts > Disable an account | Signs them out and blocks login. "Enable an account" undoes it. |
| should leave for good | Accounts > Delete an account | Permanent. The name can never be used again. |
| needs a group chat with others | Circles > New circle, then "Add an account to a circle" | Everyone in a circle has each other as contacts and shares one group chat. |

## Is the server healthy?

| Check | In `./admin.sh` |
|---|---|
| Running, uptime, memory | Server > Status |
| Config, DNS, certificates | Server > Self-checks |
| Apps cannot connect | Something is wrong > The server is down or apps cannot connect |
| Certificate warning in an app | Something is wrong > Certificate or TLS warnings in an app |

## Backups

On your computer, in the repo folder (not on the server):

```
make backup
```

- Ends with `backup: backups/<domain>-<time>.tar.age (<size>)`. That
  line means it worked.
- Chat stops for a moment while it copies; apps reconnect on their own.
- Keep a copy of `.env` somewhere other than this computer. Without the
  `BACKUP_KEY` in it, no backup can be opened.
- Restore and moving to a new server:
  [Backups and updates](18-backups.md).

## When something else is wrong

Start with **Something is wrong** in `./admin.sh`: it walks through the
usual problems. More: [Run your server](22-run-your-server.md).

Encrypted messages that "could not be decrypted", never show up, or
"No devices found to encrypt this message to": not a server problem.
The two apps speak different OMEMO versions:
[OMEMO 1 and OMEMO 2](omemo.md).
