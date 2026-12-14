---
title: Signal
description: Your Signal chats and groups in your XMPP app, through slidgnal as a linked device.
type: how-to
---

# Signal

Starts from: `signal` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `signal` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: slidgnal (slidge), at `signal.chat.example.com`. It joins
your Signal account as a linked device, like Signal Desktop.

Every chat of the Signal account you link appears on your server:
whoever runs the server can read them.

## What you need first

- Signal on your phone (your "main device"), signed in.

## Steps

1. Register with `signal.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** "Continue and scan the resulting QR codes on your main
      device" (no fields to fill in).
2. Continue; in Signal on your phone, open Settings, Linked
   devices, and scan the QR code the gateway sends in its chat.
    - **Expect:** "Login successful!" from the gateway.
    - **If** a second QR code arrives (the first one timed out), scan
      the newest.
3. Look at your contacts.
    - **Expect:** each Signal contact as
      `<Signal account ID>@signal.chat.example.com`, a long ID such as
      `730b37d5-d51f-4756-b481-a84ea7ba6935`, named after the contact's
      Signal profile (not the phone number).
4. On the server, `docker compose restart bridge-signal`, once,
   after linking.
    - **Why:** right after linking, nothing may cross in either
      direction, with no error. After a restart, messages cross both
      ways. slidgnal has an open bug with the
      same signs: the Signal connection "dies silently", "never
      receives anything from Signal again until the container is
      restarted" (slidgnal issue 93).
5. Look at your group chats.
    - **Expect:** each Signal group you are in is added to your
      bookmarks; Gajim offers to join it (a prompt to click to join). Once joined, messages cross both ways.
    - **If** group messages from Signal stop arriving: see "Known
      problems", the second item.

## Known problems

- **Files from XMPP to Signal fail.** The gateway answers with an
  error: `failed uploading attachment to Signal: failed to decode
  upload attributes: unexpected response status 400` (slidgnal issue
  104). The fix is in mautrix-signal v0.2611.0, the Signal library
  slidgnal uses, not yet in a slidgnal release.
- **A group change stops everything from Signal.** When someone else
  changes a group (title, description, avatar, disappearing-messages
  timer, access), the gateway's Signal library crashes on it:
  `panicked at rust/bridge/shared/src/zkgroup.rs:1154:10: should have
  been parsed previously:
  ZkGroupDeserializationFailure("zkgroup::api::groups::group_send_endorsement::GroupSendEndorsementsResponse")`.
  From then on no message from Signal reaches XMPP, group or 1:1;
  messages from XMPP to Signal still go out.
  **Fix:** `docker compose restart bridge-signal`; messages from Signal
  arrive again at once. The crash is fixed in mautrix-signal pull
  request 714 (in v0.2611.0), not yet in a slidgnal release, so the
  next group change can stop it again.
- **The Signal connection can stop** with no error (issue 93, step 4).
  Restart the gateway when messages stop arriving.

## Check

Linked, in the gateway's log (`docker compose logs bridge-signal`):

```
INFO:slidge.core.gateway:Login success for you@chat.example.com
```

A message each way arrives, 1:1 (step 4) and in a group (step 5).

The crash, in the gateway's log: run
`docker compose logs bridge-signal | grep -E 'panicked|Login success' | tail -1`.
A `panicked` line means messages from Signal have stopped; restart
the gateway. A `Login success` line means no crash since the last
start (a restart keeps the older log lines, hence the `tail`).

Back to [21. Bridges](../21-bridges.md).
