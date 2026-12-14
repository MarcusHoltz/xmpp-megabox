---
title: "Encryption: OMEMO 1 and OMEMO 2"
description: OMEMO comes in two versions that cannot read each other. What each app speaks, which pairs work, and what the errors mean.
type: explanation
---

# Encryption: OMEMO 1 and OMEMO 2

Starts from: two accounts on your server chat (chapter 8).
Time: about 10 minutes to read, 5 to test two apps.
Cost: nothing.

Read this before you pick apps for yourself and the people you invite.

OMEMO, the end-to-end encryption in XMPP apps (chapter 8), exists in
two versions: OMEMO 1 and OMEMO 2. They are not compatible. An app that
speaks only one of them cannot read a message encrypted in the other,
and cannot encrypt a message to someone whose apps speak only the
other. No app says "wrong OMEMO version". You get the errors below, a
message that never shows up, or both.

Your server does not choose a version and cannot convert one into the
other. It stores and passes on what the apps send.

> **Advice: stick with OMEMO 1. Do not set up OMEMO 2.**
>
> The first time an app that speaks OMEMO 2 logs in to your account
> ([Kaidan](https://www.kaidan.im), for one), it makes an OMEMO 2 key and publishes it in your
> account's OMEMO 2 device list. Some apps then use that key instead of
> OMEMO 1, the version most apps speak: apps that speak both pick the
> version per device, from the lists that device appears in ([libomemo.js](https://github.com/conversejs/libomemo.js),
> the library under [Converse.js](https://conversejs.org)). From then on your account sits on both
> sides of the gap this page describes, with some odd issues on top.
>
> **Already did it? Remove that OMEMO 2 key** (the device) from your
> account, so no other app picks it up. How depends on the app that made
> it; this guide has not tested the steps for any app.

## Short version

- **Stick with OMEMO 1** (advice above).
- Every app speaks OMEMO 1, OMEMO 2, or both.
- Two people chat encrypted only when their apps share a version.
- **[Gajim](https://gajim.org)** speaks OMEMO 1 only. **[Kaidan](https://www.kaidan.im)** speaks OMEMO 2 only. A Gajim
  user and a Kaidan user cannot chat encrypted, in either direction.
- **[Converse.js](https://conversejs.org)** (the web chat on your server, chapter 13) speaks
  both, OMEMO 2 by default. It sends its typing notifications in
  OMEMO 2, so in Gajim they show up as "This message was encrypted with
  OMEMO2 and could not be decrypted." lines between the real messages.
  The real messages arrive and read normally.
- **[Thunderbird OMEMO](https://github.com/precisioncrab/thunderbird-omemo)** speaks both and answers in the version it got.
  It has no setting for the version: the other person writes first.
- Stuck between two apps: the OMEMO 2 side switches to an OMEMO 1 app
  and removes its OMEMO 2 key.

![Which apps read each other: OMEMO 1, OMEMO 2, both](../assets/diagrams/omemo-versions.svg)

## Words

| Word | Meaning |
|---|---|
| **OMEMO 1** | The older version. Also called legacy OMEMO, `oldmemo`, or by its XML namespace `eu.siacs.conversations.axolotl`. The namespace names [Conversations](https://conversations.im), the Android app where OMEMO started. |
| **OMEMO 2** | The newer version, [XEP-0384](https://xmpp.org/extensions/xep-0384.html) 0.8.0 and later (from 2021). Also called `twomemo`; namespace `urn:xmpp:omemo:2`. |
| **Device** | One app on one phone or computer, logged in to an account. Every device makes its own OMEMO keys. Two apps on one laptop are two devices. |
| **Device list** | The account's devices and their public keys, which each app publishes on the account's server. There is one list per version: an app that speaks only OMEMO 1 appears only in the OMEMO 1 list. |
| **Plain text** | A message without OMEMO. TLS still protects it on the way to the server (chapter 8), but the server can read it. |

## How an encrypted message is sent

```
alice writes "hi" in an OMEMO 1 app

  1. her app reads bob's OMEMO 1 device list on the server,
     and alice's own OMEMO 1 list (her other devices)

  2. it locks "hi" once, then adds one key per device it found:

        +------------------------------+
        |  "hi", locked                |
        |  key for bob's phone         |  <- bob's OMEMO 1 list
        |  key for bob's laptop        |  <- bob's OMEMO 1 list
        |  key for alice's tablet      |  <- alice's OMEMO 1 list
        +------------------------------+

  3. the server passes it to every app logged in to bob's account,
     and to alice's other apps. Each app opens it with its own key.
```

What follows from this:

- A device that was not in the list when the message was sent has no
  key in it, and never will. A new login, a reinstalled app or a
  cleared browser cannot open older messages.
- An app of the other version, logged in to the same account, gets the
  message too. It has no key in it and shows "could not be decrypted",
  or nothing at all (Kaidan).
- Every device has its own keys. Contacts see a "new device" when you
  add one, and should check its fingerprint (the safety code) once.
- An app's keys live in its own data. Wiping the app's data loses them
  for good; the app makes new ones, and your contacts must check them
  again.
- A new address (changing the name, chapter 3) means contacts add you
  again, and OMEMO trust starts over.

## Why a reply fails: the two device lists

The server keeps two device lists per account, one per version:

```
                  your server, chat.example.com
  +---------------------------------------------------------+
  |  alice@chat.example.com                                 |
  |      OMEMO 1 list:  Gajim (desktop)                     |
  |      OMEMO 2 list:  (empty)                             |
  |                                                         |
  |  bob@chat.example.com                                   |
  |      OMEMO 1 list:  (empty)                             |
  |      OMEMO 2 list:  Kaidan (phone)                      |
  +---------------------------------------------------------+

  alice, in Gajim, writes to bob:
      Gajim reads bob's OMEMO 1 list ......... empty
      nothing to encrypt to

  bob, in Kaidan, writes to alice:
      Kaidan reads alice's OMEMO 2 list ...... empty
      nothing to encrypt to
```

Now alice also logs in with an app that speaks OMEMO 2. Her OMEMO 2
list is no longer empty:

```
  bob, in Kaidan, writes to alice:
      Kaidan reads alice's OMEMO 2 list ...... her OMEMO 2 app
      sends the message, locked for that app only

  alice's OMEMO 2 app:   shows the message
  alice's Gajim:         gets it too, has no key in it:
                         "This message was encrypted with OMEMO2
                          and could not be decrypted."

  alice replies from Gajim:
      Gajim reads bob's OMEMO 1 list ......... still empty
      "No devices found to encrypt this message to.
       Querying for devices now…"
```

The message came in fine, on another device, and still the reply
fails: there is no OMEMO 1 public key for bob anywhere. Replying from
the app that shows the message works.

## The five kinds of app

| Kind | Reads | Sends | Tested app |
|---|---|---|---|
| OMEMO 1 | 1 | 1 | Gajim |
| OMEMO 2 | 2 | 2 | Kaidan |
| OMEMO 1 / OMEMO 2, default 2 | 1 and 2 | 2 by default | Converse.js |
| OMEMO 1 / OMEMO 2, default 1 | 1 and 2 | 1 by default | none tested |
| OMEMO 1 / OMEMO 2, follows | 1 and 2 | the version it got from that person | Thunderbird OMEMO |

- "Reads 2 only" in practice: Kaidan does not show an OMEMO 1 message
  at all. No error, no placeholder.
- Converse.js sends OMEMO 2 by default, but its messages to a Gajim
  user arrived readable in testing; only its typing notifications did
  not.

## Which pairs work

Encrypted chat between two people, both directions:

| | Gajim | Kaidan | Converse.js | Thunderbird OMEMO |
|---|---|---|---|---|
| **Gajim** | yes | **no** | yes, with "could not be decrypted" lines in Gajim | yes, Gajim writes first (expected) |
| **Kaidan** | **no** | yes | yes (expected) | yes, Kaidan writes first (expected) |
| **Converse.js** | yes, with "could not be decrypted" lines in Gajim | yes (expected) | yes | yes, Converse.js writes first (expected) |
| **Thunderbird OMEMO** | yes, Gajim writes first (expected) | yes, Kaidan writes first (expected) | yes, Converse.js writes first (expected) | not known: both wait for a first message |

- Tested in December 2026: Gajim with Kaidan, Converse.js with Gajim,
  Thunderbird OMEMO receiving and sending both versions.
- (expected): not tested as a pair; follows from the kinds table.
- Apps change. A newer version of any of them may behave differently;
  test your pairs ("Test two apps" below).

## The apps, one by one

### Gajim: OMEMO 1 only

Desktop app for Windows and Linux: [gajim.org](https://gajim.org). Chapter 8 uses it.

| What | Answer |
|---|---|
| Reads | OMEMO 1 |
| Sends | OMEMO 1 |
| Calls | none (turned off since Gajim 2.0.0, chapter 12) |
| Plain text | yes, encryption turns on and off per chat |

- No OMEMO 2. An OMEMO 2 message shows as "This message was encrypted
  with OMEMO2 and could not be decrypted." Gajim's issue tracker shows
  the same line with `None` in place of `OMEMO2` ([issue 12790](https://dev.gajim.org/gajim/gajim/-/issues/12790), "Handle
  and ignore OMEMO2 xml elements when not recognized").
- With Kaidan: no encrypted chat either way ("Why a reply fails",
  above). Gajim's OMEMO 1 messages never show in Kaidan; Gajim cannot
  encrypt to a Kaidan-only account.
- With Converse.js: the messages arrive and read normally, but every
  time the Converse.js user types, Gajim adds a line it cannot decrypt
  (Converse.js, below).
- Keep Gajim anyway. It has more features than any other app here,
  and its **Discover Services** (the account's menu) reaches everything
  your server offers in one window:
    - register with the bridges ([slidge](https://slidge.im) gateways, chapter 21) and the
      IRC gateway (biboumi, [IRC](bridges/irc.md));
    - Prosody's admin commands, such as "Create new account invite"
      (chapter 11);
    - group chats on `conference.chat.example.com` (chapter 8);
    - every other service on the server.

  Other apps have some of these (chapter 21 lists them); Gajim has
  all of them. Keep your contacts on OMEMO 1 apps too.

### Kaidan: OMEMO 2 only

Chat app: [kaidan.im](https://www.kaidan.im).

| What | Answer |
|---|---|
| Reads | OMEMO 2 |
| Sends | OMEMO 2 |
| Plain text | yes, sends and receives it; encryption turns on and off |

- An OMEMO 1 message does not show up in Kaidan at all: no error, no
  placeholder, nothing. A Gajim user's encrypted messages to a Kaidan
  user disappear without a trace on the Kaidan side.
- An app that speaks only OMEMO 1 finds no keys for a Kaidan-only
  account and cannot encrypt to it ("No devices found to encrypt this
  message to. Querying for devices now…").
- With an OMEMO 1 contact: switch to an OMEMO 1 app and remove the
  OMEMO 2 key (advice at the top).

### Converse.js: OMEMO 1 and 2, OMEMO 2 by default

The web chat on your server, `https://chat.example.com/web` (chapter
13). Project: [conversejs.org](https://conversejs.org). `make deploy`
builds it from the newest Converse.js release, so what it does can
change with an update. OMEMO 2 support arrived in
[Converse.js 14.0.0](https://github.com/conversejs/converse.js/releases/tag/v14.0.0).

| What | Answer |
|---|---|
| Reads | OMEMO 1 and OMEMO 2 |
| Sends | OMEMO 2 by default |
| Plain text | yes, the lock button under the message box |

- It sends the "is typing" notification in OMEMO 2. An OMEMO 1 app
  cannot open it, so every time the Converse.js user types, Gajim
  shows a line that it could not decrypt. The real message still
  arrives and reads normally, between those lines. From a test, as
  Gajim shows it:

    ```
    Tue 08 Dec 2026 07:45:27 PM  - gajim-user:
    Gajim joins the party
    Tue 08 Dec 2026 07:47:35 PM  - conversejs-user:
    This message was encrypted with OMEMO2 and could not be decrypted.
    Tue 08 Dec 2026 07:47:36 PM  - conversejs-user:
    hahaha
    ```

    The 07:47:35 line is the typing notification. The 07:47:36 line is
    the message. Nothing is lost; ignore the lines. Gajim's [issue 12790](https://dev.gajim.org/gajim/gajim/-/issues/12790)
    names presence and read markers as likely sources of the same lines.

- OMEMO is on only when **This is a trusted device** is ticked at
  login. Unticked, there is no lock button and encrypted messages show
  "This is an OMEMO encrypted message which your client doesn't seem to
  support" (chapter 13 has every detail of the lock button and that
  message).

### Thunderbird OMEMO: OMEMO 1 and 2, follows the other side

An add-on for [Thunderbird](https://www.thunderbird.net) (desktop email, calendar, address book and
chat) that adds OMEMO to its built-in XMPP chat:
[github.com/precisioncrab/thunderbird-omemo](https://github.com/precisioncrab/thunderbird-omemo).

| What | Answer |
|---|---|
| Reads | OMEMO 1 and OMEMO 2 |
| Sends | the version of the message it got from that person |
| Group chats | not supported yet |
| Calls | not in the free add-on (a paid version adds them) |

- Whatever version it got, that is the version it answers in.
- It has no setting to pick a version. To make it use the version the
  other app speaks, the other person sends the first encrypted message.
- One-to-one chats only.
- Not on `addons.thunderbird.net`: install the unsigned `.xpi` from the
  project's [GitHub Releases](https://github.com/precisioncrab/thunderbird-omemo/releases), with Thunderbird set to allow unsigned
  add-ons and its built-in OTR encryption turned off. Tested on Windows
  with Thunderbird 156 and 158; the add-on allows Thunderbird 128 and
  later.

### Apps not tested here

These have OMEMO, but were not tested for this page:

- [Conversations](https://conversations.im) (Android)
- [Monocles](https://codeberg.org/monocles/monocles_chat) (Android)
- [Monal](https://monal-im.org) (iPhone, iPad, Mac)
- [Siskin](https://siskin.im) (iPhone, iPad)
- [Dino](https://dino.im) (Linux)
- [Movim](https://movim.eu) (browser, chapter 14)

More apps, by platform: [xmpp.org/software](https://xmpp.org/software/). Test them with your
contacts' apps before you rely on encryption.

## Test two apps

Do this once for each pair of apps your people will use.

1. Log in to app A as one account and app B as another (chapter
   8 makes two). Add each other as contacts.
2. In app A, turn on OMEMO for the chat and send `test 1`.
    - **Expect:** app B shows `test 1`.
    - **If** app A says "No devices found to encrypt this message to":
      app B has published no keys in app A's version. They do not
      share a version.
    - **If** app B shows "could not be decrypted", or nothing at all:
      app B cannot read app A's version.
    - **If** app A or B is Thunderbird OMEMO: send step 2 from the
      other app.
3. In app B, with OMEMO on, reply `test 2`.
    - **Expect:** app A shows `test 2`. The pair works both ways.
4. Type in each app for a few seconds without sending.
    - **Expect:** no new lines in the other app. Lines that "could not
      be decrypted" mean typing notifications in a version the other
      app does not read (Converse.js to Gajim); harmless.

## When two apps do not match

| Fix | What it costs |
|---|---|
| **Recommended:** the OMEMO 2 side switches to an OMEMO 1 app and removes its OMEMO 2 key (advice at the top) | another app, and new keys for contacts to check |
| Turn encryption off on both sides (Gajim, Kaidan and Converse.js all can) | the server can read every message; TLS still protects the way to the server |

## Group chats

- OMEMO in a group chat needs a private room that shows members'
  addresses (members-only). A circle's group chat is one (chapter 11).
- The same rule holds per member: a message sent from an OMEMO 1 app
  is locked for the members' OMEMO 1 devices only. A member with only
  an OMEMO 2 app cannot read it.
- Thunderbird OMEMO does not encrypt in group chats yet.

## Messages you may see

| You see | Where | Why | What to do |
|---|---|---|---|
| `No devices found to encrypt this message to. Querying for devices now…` | the app you write in | the other person has no device in your app's version | both sides on OMEMO 1 apps |
| `This message was encrypted with OMEMO2 and could not be decrypted.` between readable messages | Gajim, chatting with Converse.js | Converse.js sends typing notifications in OMEMO 2 | nothing; the messages arrive |
| The same line, in place of a message | Gajim | the sender's app used OMEMO 2, for another of your devices | the sender switches to an OMEMO 1 app; remove the OMEMO 2 key on your side |
| Nothing; the sender says they wrote | Kaidan | the sender's app used OMEMO 1; Kaidan does not show it | the Kaidan user switches to an OMEMO 1 app |
| `This is an OMEMO encrypted message which your client doesn't seem to support` | Converse.js, or any app with OMEMO off | this browser has OMEMO off, or had no keys when the message was sent | chapter 13 |
| Older messages unreadable on a new device | any app | each message is locked to the devices listed when it was sent | read them on an older device |

## Links

- [Gajim](https://gajim.org), [Kaidan](https://www.kaidan.im), [Converse.js](https://conversejs.org), [Thunderbird OMEMO](https://github.com/precisioncrab/thunderbird-omemo)
- [XEP-0384: OMEMO Encryption](https://xmpp.org/extensions/xep-0384.html),
  the standard for both versions
- [libomemo.js](https://github.com/conversejs/libomemo.js): picks the version per device (its README)
- [Converse.js 14.0.0 release notes](https://github.com/conversejs/converse.js/releases/tag/v14.0.0):
  OMEMO 2 support
- [Gajim issue 12790](https://dev.gajim.org/gajim/gajim/-/issues/12790):
  Converse.js's OMEMO 2 elements show as undecryptable lines in Gajim

## Check

- You know which version each app you and your people use speaks.
- Each pair you use passed "Test two apps", both ways.

Next: [11. Invite friends, phones and push](11-invites.md).
