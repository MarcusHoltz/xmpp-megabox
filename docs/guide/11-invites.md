---
title: Invite friends, phones and push
description: Invite links, invites that add you as a contact, phone push, and an optional signup page with checks.
type: how-to
---

# 11. Invite friends, phones and push

Starts from: `make deploy` ends without an error (chapter 10).
Time: about 5 minutes.
Cost: nothing.

Covers: who can make an account, how invite links work and the ways
to make them, invite a friend with a link, invite a
friend as your contact,
circles (new people start with contacts and a group chat) and their
chat's topic, a welcome
message for new accounts, the signups chat, push on
phones, the email account for a gated signup, signup with a
gate, Authentik's admin pages by SSH tunnel.

## Who can make an account

`SIGNUP` in `.env` decides it. Change it, then run `make deploy`.

| `SIGNUP` | From a chat app, without an invite | Invite links | Signup page |
|---|---|---|---|
| `invite` | refused | one account per link | off |
| `gated` | refused | one account per link | on ("Signup with a gate" below) |
| `open` | anyone | one account per link | off |
| `closed` | refused | refused | off |

- No `SIGNUP` line in `.env` means `open`: anyone can make an account
  from a chat app.
- `closed` means no new accounts at all. `make invite` and the invite
  row of `./admin.sh` stop with `SIGNUP=closed: no new accounts (guide
  chapter 11)`. A link made before leads to a page that is not found.
  Existing accounts keep working, and so do contact invites between
  them.
- Invite links include the ones users make in their app with
  `USER_INVITES=on` ("Invite a friend as your contact").
- The web chat's login page (Converse.js, `web` profile) shows
  "Create an account" only with `open`.

## Invite links

An invite link is a code on your server, as a web address:
`https://chat.example.com/invites_page?` followed by the code.

How it works:

- The link opens a page on your server, "Invite to chat.example.com":
  a list of chat apps to install (Conversations, Monal, Gajim, Dino
  and others), **Scan with mobile device** to open the link on a phone,
  and "register an account manually" for a form in the browser.
- The apps on that list do not all speak the same OMEMO version, and
  two apps of different versions cannot chat encrypted
  ([Gajim](https://gajim.org) with [Kaidan](https://www.kaidan.im), for one). **Tell the friend to pick an OMEMO 1 app** and to
  stay away from OMEMO 2: [OMEMO 1 and OMEMO 2](omemo.md).
- The friend picks a name and password. The account exists from that
  moment.
- A used link, an expired one or a made-up one shows "Sorry, it looks
  like this invite code has expired!".
- With `SIGNUP=closed` no link works ("Who can make an account").

What a link gives:

- One account on your server, with the name the friend picks.
- A circle, where the Circle column below names one ("Circles"). The account
  starts with the circle's members as contacts and its group chat.
- A contact invite also adds the user it was made for as a contact,
  both ways ("Invite a friend as your contact").

How long it lasts:

| Link | Lasts |
|---|---|
| Invite link, any way below | 1 week, or until used |
| Server command with `--expires-after` | what you set: `3h`, `1d`, `2w` |
| Password reset link (`invite create_reset`) | 1 day |
| Email link from the signup page (`gated`) | 30 minutes; the invite behind it lasts 1 week |

Ways to make one:

| Way | Where | Circle |
|---|---|---|
| `make invite` | server | default |
| `./admin.sh`, Invites, **New invite link** (also under Accounts) | server | asks: Enter for default, an id, `-` for none |
| `prosodyctl shell invite create_account chat.example.com` | server | only with `--group ID` |
| `prosodyctl shell invite create_contact alice@chat.example.com --allow-registration` | server | default if alice is an admin |
| App, admin command "Create new account invite" | your app | default |
| App, "Create new contact invite" | anyone's app | default if an admin made it, none otherwise |
| The signup page (`SIGNUP=gated`) | browser | none |

- The server commands run as
  `docker compose exec prosody prosodyctl shell ...` in the
  `xmpp-megabox` folder. `--expires-after 1d` on `create_account`
  changes the 1 week.
- A user who is not an admin makes new accounts from their app only
  with `USER_INVITES=on`. Otherwise their link adds a contact who
  already has an account somewhere.
- Every link not used yet: `./admin.sh`, Invites, **Pending invites**.
  Take one back: **Revoke an invite**.
- Authentik (the signup page) has invitations of its own, sent by
  email to chosen addresses. This server does not use them.

Which to use:

- One person you know: `make invite`. It prints only the link.
- Another circle, or none: `./admin.sh`, **New invite link**.
- A link that should stop working sooner: the server command with
  `--expires-after`.
- People you do not know, many of them: `SIGNUP=gated`, the signup
  page.
- A trusted group that brings in its own friends: `USER_INVITES=on`.

## Invite a friend

An invite is a link that makes one new account on your server. Send it
any way you like (text message, email). It works once and expires after
one week. The new account joins the default circle (see "Circles"
below): it starts with the circle's members as contacts and its group
chat.

The link opens a page on your server that lists chat apps for the
friend's phone or computer. The friend either installs an app from the
page, or picks a name and password in the page's form.

1. On the server (chapter 8 shows how to log in to it):

    ```
    cd xmpp-megabox && make invite
    ```

    - **Expect:** one line, the link:
      `https://chat.example.com/invites_page?` followed by a code.
    - **If** `make invite: SIGNUP=closed: no new accounts`: set
      `SIGNUP=invite` (or `gated`) in `.env` and run `make deploy`.
2. Open the link in a browser.
    - **Expect:** a page titled "Invite to chat.example.com" with a
      list of apps (Conversations, Monal, Gajim, Dino and others) and a
      link "register an account manually" for the browser form.
3. Send the link to your friend.
    - To take a link back before it is used, on the server:
      `docker compose exec prosody prosodyctl shell invite list
      chat.example.com` shows the codes, and
      `docker compose exec prosody prosodyctl shell invite delete
      chat.example.com CODE` removes one.

## Invite a friend as your contact

An invite made for one of your users adds that user as a contact of the
new account, both ways: each sees when the other is online, with no
contact request to accept.

Who can make one: by default (`USER_INVITES=off` in `.env`) only you,
the admin. An invite a user makes inside their app then only works for
someone who already has an account somewhere; it cannot make a new
account on your server. Set `USER_INVITES=on` and run `make deploy` to
let every user invite new people from their app.

1. On the server, for your user alice:

    ```
    cd xmpp-megabox
    docker compose exec prosody prosodyctl shell invite create_contact \
      alice@chat.example.com --allow-registration
    ```

    - **Expect:** `OK: https://chat.example.com/invites_page?` followed
      by a code. Send the link (without `OK: `) as in "Invite a friend".

## Circles: new people start with contacts and a group chat

A circle is a set of accounts on your server whose members are each
other's contacts, with no contact request to accept, and who share one
group chat. A new person who joins a circle sees its members and the
chat in their app at their first login, instead of an empty list.

Think of each circle as a family plan on a phone: join it and
everyone's number lands in your contacts, yours lands in theirs, and
you are all in one group chat. That is all it does.

Make as many circles as you have groups of people. For example:

| Circle | Who | What they get |
|---|---|---|
| `soccer` | the team | each other as contacts, a soccer chat |
| `wife-family` | your wife's family | each other, their own chat |
| `close-family` | your parents and siblings | each other, their own chat |
| `minecraft` | your kid's high school Minecraft club | each other, the club's chat |

One person can be in several circles. If you are in `soccer` and
`close-family`, you see both sets of people and both chats. The soccer
team does not get your family as contacts: circles never mix.

What circles are not:

- Not a wall. They block nothing: anyone on your server can message
  anyone, in a circle or not, and people on other servers too
  (`FEDERATION=on`).
- Not permissions or ranks, like Active Directory groups or Matrix
  power levels. There are no global groups, no "this group may talk to
  that group" rules, and every member is equal. Not even the admin can
  change a circle chat's topic or remove someone from it in an app; do
  that with `./admin.sh`.
- Not visible to outsiders. Only members open a circle's chat.

They save you adding contacts and inviting people to a chat by hand,
one person at a time.

Your server has one circle from the start: `default`, named after your
domain (`chat.example.com`), with its group chat of the same name. It
starts with no members.

What joins `default` on its own:

- An account from `make invite`, or from `./admin.sh`'s invite rows
  when you press Enter at the circle question.
- An account from an invite you, the admin, make in your app ("Create
  new account invite", or a contact invite).
- An account from a contact invite you make on the server with
  `invite create_contact` for an admin account.

What does not:

- Accounts that existed before (yours too): add them (step 1).
- A contact invite made in the app by someone who is not an admin. A
  member's invite would otherwise show a stranger everyone's online
  status, avatar and contacts-only posts.
- `invite create_account` typed without `--group`, password reset
  links, the signup page (`SIGNUP=gated`) and open signup.

What members see of each other: what contacts see. Online status,
profile and avatar, contacts-only blog posts, and they can message each
other. The circle's chat is members-only and shows members' addresses,
so OMEMO works in it.

1. Add yourself and the people who already have accounts. On
   the server, `./admin.sh`, then Circles, then "Add an account to a
   circle" (circle `default`) for each, or "Add every account to a
   circle": it lists every account it will add first, including bridge
   bots. The command it runs:

    ```
    cd xmpp-megabox
    docker compose exec prosody prosodyctl shell circle add \
      chat.example.com default alice@chat.example.com
    ```

    - **Expect:** `OK: added alice@chat.example.com to default`; in
      alice's app, every other member under the contact group
      `chat.example.com` and the group chat `chat.example.com`.
2. To make another circle (a team, the family), Circles, then
   "New circle": a name and an id. The name is what apps show and
   cannot be changed later. Then add people to it as in step 1; the
   invite rows ask which circle the new account joins.

How it behaves:

- Removing someone from a circle, or deleting a circle, keeps the
  contacts on both sides. Remove them in the app if needed.
- Deleting `default`: the server makes a new, empty `default` at its
  next restart. Until then `make invite` and the invite rows refuse to
  make an invite for it.
- While two people share a circle, a contact one of them removes comes
  back at their next login.
- People who were contacts before keep the contact group they had.
  Someone in two circles shows under the first circle's group.
- Circles hold accounts of your server only.
- Every login checks the account's contacts in each of its circles:
  circles are meant for family and team sizes, not thousands.

Check, on the server:

```
cd xmpp-megabox
docker compose exec prosody prosodyctl shell circle members chat.example.com default
```

- **Expect:** one address per line, then `OK: N members`.

### Topic of a circle's chat

Each circle's chat has a topic: one line apps show at the top of the
chat. Members only: someone outside the circle cannot open the chat
(`registration-required`), so they never see it. That makes it a place
for what only that circle should know, like a voice server's address.

Nobody can change it from an app. The chat has no owner; every member,
the admin included, is a plain member, and a member who tries gets
`forbidden`. Set it on the server instead:

1. `./admin.sh`, Circles, "Topic of a circle's chat".
2. The circle's id (`default`, or one from "List circles").
3. It shows the chat's address and the topic now, then asks for the
   new one: one line, Enter keeps it, `-` removes it.

- **Expect:** `OK: topic set.` Members in the chat see the new topic
  at once; the others at their next join. It stays across restarts
  and `make deploy` (it is kept with the chat in `data/`).

The row runs this in `prosodyctl shell`. By hand, for `default` on
`chat.example.com`, open the shell:

```
cd xmpp-megabox
docker compose exec prosody prosodyctl shell
```

Then type it as one line (the shell forgets `local r` at the end of
each line):

```
> local r = prosody.hosts['conference.chat.example.com'].modules.muc.get_room_from_jid(require 'prosody.core.modulemanager'.get_module('chat.example.com', 'groups_internal').get_group_chats('default')[1].jid); r:set_subject(r.jid, 'Voice chat: mumble://voice.example.com'); r:save(true)
```

- **Expect:** `| Result: nil`. In the text, a `'` must be written `\'`.

Who sees it, tested:

| Account | Sees the topic |
|---|---|
| Member of the circle | Yes |
| Not in the circle, the admin included | No: cannot open the chat |
| From the signup page (`SIGNUP=gated`) | No, until you add it to the circle (step 1 above), which also makes it a contact of every member |

In Converse (the web app at `/web`), tested with 14.0.1: a member's
login opens the circle's chat on its own (from the bookmark), the
topic under the chat's name. An `https://` link in the topic is clickable;
`mumble://` and other app links show as plain text. So for a voice
server, give the plain address people type into their app, or an
`https://` page that explains how to join.

For people who signed up on their own, use the welcome message
(next section) instead: it reaches them without making them anyone's
contact. They are also in the signups chat ("Signups chat" below).

## Welcome message for new accounts

One chat message the server sends to each new account, once, right
after signup. Use it for what only people with an account should see:
the address of your voice server, a second chat service, house rules,
where to ask for help. It is not on the front page or the signup page.

It comes from your domain (`chat.example.com`) as a normal chat
message, so it waits in the account until the person first logs in.
Replies to it go nowhere.

In Converse (the web app at `/web`), tested with 14.0.1, it shows
under "Announcements" in the side bar, from `chat.example.com`. A
`mumble://` link in it shows as plain text, not clickable (an
`https://` link in a circle chat's topic is clickable; one in this
message was not tested). Other apps were not tested.

Off until you set it. No `WELCOME_MESSAGE` line in `.env` means off.

### Who gets it

| How the account was made | Gets it |
|---|---|
| Invite link, then the web form (`make invite`, `./admin.sh` invite rows, invites made in an app) | Yes |
| Signup page (`SIGNUP=gated`) | Yes |
| Signup inside an app with an invite, or open signup | Yes (from Prosody's source; not tested end to end) |
| `./admin.sh`, Accounts, "Add an account" (`prosodyctl adduser`) | No |
| Accounts that existed before you set it | No |
| Accounts made after you change it, with the old text | No: each account gets the text set at its signup |

Prosody's `mod_welcome` sends it on the server's `user-registered`
event. The web form and in-app signup fire that event;
`prosodyctl adduser` does not.

### Set it with `./admin.sh`

1. On your computer, in the repo folder: `./admin.sh setup`, row
   "Welcome message" (row 13), `e`.
2. Type the message on one line, Enter, then `y` to save.
3. `make deploy`.

- **Expect:** the row shows your text instead of `off`. In `.env`, a
  line like:

    ```
    WELCOME_MESSAGE='Hi $username, voice chat: mumble://voice.example.com'
    ```

To change it, do the same with the new text. To turn it off, type `-`
at the prompt, save, then `make deploy`.

### Set it by hand in `.env`

One line, `WELCOME_MESSAGE=` then the text. Two words are filled in:

| Word | Becomes |
|---|---|
| `$username` | the new account's name (`alice`) |
| `$host` | your domain (`chat.example.com`) |

Quoting, as docker compose reads `.env` (each case tested):

| Line in `.env` | What the account gets |
|---|---|
| `WELCOME_MESSAGE='Hi $username, voice: mumble://voice.example.com'` | `Hi alice, voice: mumble://voice.example.com` |
| `WELCOME_MESSAGE=Here's the voice server: mumble://voice.example.com` | the whole text, `'` included |
| `WELCOME_MESSAGE=Hi $username` (no quotes) | `Hi ` (compose empties `$username`) |
| `WELCOME_MESSAGE="Hi $username, voice"` (double quotes) | `Hi , voice` (compose empties `$username` here too) |
| `WELCOME_MESSAGE=Hi there #general` (no quotes) | `Hi there` (the rest is a comment) |
| `WELCOME_MESSAGE='Hi $username, here's voice'` | nothing: every docker compose command stops with `failed to read .env: ... unexpected character "'"` |

So: text with `$` or `#` goes in single quotes, and then has no `'`
inside. Write `’` instead (`here’s`). `./admin.sh` quotes for you and
refuses a `'` together with `$` or `#`. Its row 13 also shows a
hand-written line with one of the mistakes above in red, with `!`.

Then `make deploy`. It copies `WELCOME_MESSAGE` to the server's `.env`
and recreates Prosody, which drops connected apps for a few seconds;
they reconnect on their own.

Editing `.env` on the server instead works until the next
`make deploy`, which writes the server's `.env` from your computer's
again. Keep the text in your computer's `.env`.

### Check

On the server, in `xmpp-megabox`:

```
docker compose exec prosody sh -c 'printf "%s\n" "$WELCOME_MESSAGE"'
docker compose exec prosody prosodyctl shell module list chat.example.com | grep welcome
```

- **Expect:** your text, with `$username` and `$host` still as words,
  then a line `welcome`. No `welcome` line: the message is off.

Then make a test account from an invite link (`make invite`), log in
with it and read the message from `chat.example.com`. Pick a throwaway
name: "Delete an account" (`./admin.sh`, Accounts) removes the test
account, and a deleted name can never be used again.

## Signups chat: people who signed up on their own

With `SIGNUP=gated` or `SIGNUP=open`, everyone who signs up on their
own lands in one group chat, `signups@conference.chat.example.com`,
named "Signups". You and the other admins own it. Use it to greet
them, post news, or answer questions, without adding them to your
contacts or to a circle.

| How the account was made | In the signups chat | Role `signup` |
|---|---|---|
| Signup page (`SIGNUP=gated`) | yes | yes |
| Open signup from an app (`SIGNUP=open`, no invite) | yes | yes |
| Invite link you made (`make invite`, `./admin.sh` invite rows) | no | no |
| Circle invite, invite made in an app | no | no |
| `./admin.sh`, Accounts, "Add an account" (`prosodyctl adduser`) | no | no |

- With `SIGNUP=invite` or `closed` nothing new happens. The chat and
  its members stay.
- Accounts made before this feature are not added.
- Tested on a local copy: the signup page path through Authentik's
  invite, and open signup from an app (in-band registration, no
  invite). Not tested: "Create an account" in Converse.

What a signup gets:

- Membership of the chat, and a bookmark with autojoin, so the chat
  shows in their app at first login.
- A second role, `signup`, next to the normal `prosody:registered`.
  It grants nothing. It records that the account came from the signup
  page or open signup.

What you get as admin (every address on the `ADMINS` line):

- Owner of the chat, set at each Prosody start. No bookmark: you are
  not in the chat, so members do not see you.
- No `ADMINS` line means `admin@chat.example.com`. If that account
  does not exist, the chat has no owner (seen on a live server). The
  `./admin.sh` rows below work with or without an owner.
- An admin you remove from `ADMINS` stays owner until you remove them
  in an app.

The chat is members-only and not listed: people who are not members
get "registration required" and cannot find it. Members cannot invite
others (tested: `forbidden`).

### What members see of you

Tested with two members and an owner on a local copy:

| You | Members see |
|---|---|
| Do not join the chat | nothing: no name, no address |
| Ask for the list of owners, members or banned (members asking) | refused (`forbidden`) |
| Join the chat by its address from your app | your nickname, marked owner/moderator; not your address |
| Set the topic from your app | the topic, with your nickname as the one who set it |
| Post, kick, ban, topic with `./admin.sh` | only the chat's own address, no name |

You, as owner in the chat, see each member's address. Members see only
nicknames.

So for an anonymous chat: moderate with `./admin.sh`. To join from
your app anyway, open `signups@conference.chat.example.com` by address
(the server makes no bookmark for admins) and pick a nickname that is
not your account name.

### Moderate with `./admin.sh`

On the server, `./admin.sh`, Group chats. Each row acts as the server
itself, so it needs no owner and shows no name.

| Row | What it does |
|---|---|
| Post to the signups chat | one line to everyone, from the chat's address; kept in its history, so members who join later see it |
| Kick from the signups chat | asks for the account; out of the chat now on every device; still a member, so back at the next login |
| ! Ban from the signups chat | asks for the account, then `yes`; out now and cannot join again; kept across restarts; the account itself keeps working |
| Unban from the signups chat | undoes the ban; a signup (role `signup`) is a member again, back at the next login; any other account only loses the ban, it does not become a member |
| Topic of the signups chat | shows the topic, asks for the new one: Enter keeps it, `-` removes it |

- An account is a name (`alice`) or address (`alice@chat.example.com`),
  only on your domain. Upper case is fine (`Alice` is `alice`). Ban refuses an owner (an admin) and a name with
  no account.
- Any text works in a message or topic: quotes, `$`, `\`, emoji.
- "Not done: no signups chat": the chat is missing. With
  `SIGNUP=open` or `gated`, Prosody makes it again at the next start,
  and the next signup makes it at once. Members from before are not
  added back.

From your app instead: as owner you can kick and ban like in any chat
you own, but members see your nickname.

### Check

On the server, in `xmpp-megabox`:

```
docker compose exec prosody prosodyctl shell muc affiliations signups@conference.chat.example.com
```

- **Expect:** your admin as `owner`, each signup as `member`.

List accounts with the `signup` role: `./admin.sh`, Accounts, "List
signup accounts". Or by hand (one line, `prosodyctl shell`):

```
docker compose exec prosody prosodyctl shell
> local um = require 'prosody.core.usermanager'; return table.concat(um.get_users_with_role('signup', 'chat.example.com'), ' ')
```

- **Expect:** `Result:` then the account names.

Code and details:
[`mod_signups`](../../services/prosody/modules/mod_signups/README.md).

## Push on phones

iPhone apps (Monal, Siskin) cannot keep a connection to your server
while in the background; Conversations on Android can, or can use push
too. When a message arrives for a sleeping app, your server sends a
short "wake up" (a push) to the push service the app named. The app
then connects and fetches the message itself.

What the push service sees: that you got something, and when. Not the
text and not who sent it: the server sends neither (Prosody's default;
the text field holds only "New Message!").

Groups: when you are away from a group you joined, its messages still
reach you and wake your phone the same way.

Nothing to set up: apps turn push on by themselves.

## Email account for a gated signup

`SIGNUP=gated` (a signup page with checks, before anyone gets an
invite) sends each new person an email with a link to confirm their
address. Your server needs an email account to send from. This guide
uses Forward Email (forwardemail.net). Another provider works when it
meets both rules below; then use its values in step 5.

| Rule | Why | Fails with |
|---|---|---|
| SMTP with SSL from the first byte, usually port 465 | `compose.yaml` sets `AUTHENTIK_EMAIL__USE_SSL: "true"` and `USE_TLS: "false"` | Providers that offer only STARTTLS on port 587 |
| The login name is the email address mail is sent from | `compose.yaml` uses `SMTP_USERNAME` as the From address, and `./admin.sh setup` accepts only an email address there | Logins like SendGrid's `apikey` or Amazon SES access keys |

Forward Email facts (its FAQ and guides):

- Sending through its server (outbound SMTP) needs a paid plan.
- Each domain is approved for sending first: often at once when its
  DNS records check out, otherwise a person reviews it, "usually"
  within 24 hours.
- New senders can send 300 emails a day.

1. At forwardemail.net, make an account, pick a paid plan, and
   add your domain (**My Account**, **Domains**).
2. In the left menu under your domain, open **Outbound SMTP**.
   It lists DNS records to add at your DNS host (Cloudflare in this
   guide): a verification TXT record, SPF, DKIM, a Return-Path CNAME
   and DMARC. Add each one exactly as shown.
    - **Expect:**
        - TXT on the domain: `forward-email-site-verification=...` and
          an SPF record with `include:spf.forwardemail.net`;
        - TXT on `_dmarc.`: `v=DMARC1; p=reject; ...`;
        - CNAME `fe-bounces.` to `forwardemail.net`.
    - Your domain may already have an SPF record (one per domain is
      allowed): add `include:spf.forwardemail.net` to it instead of
      making a second one.
3. Open **Mailboxes**, make a new one:
    - **Name:** `signup` (the address becomes `signup@yourdomain`).
    - **Active:** on.
    - **Forwarding Recipients:** your own address, so replies and
      bounces reach you.
    - **SMTP Outbound Limit:** optional; a daily cap such as `100` limits
      the damage if the password ever leaks (`0` means the domain's
      limit).
    - **Update Mailbox**.
4. Get its password: **Generate Password** for the `signup`
   mailbox (Forward Email's guide: **My Account**, **Domains**, then
   the aliases list, now called **Mailboxes**). Copy it once; it is not
   shown again.
5. On your computer, add four lines to `.env`, the password in
   single quotes (it can contain `#`, which would otherwise start a
   comment):

    ```
    SMTP_HOST=smtp.forwardemail.net
    SMTP_PORT=465
    SMTP_USERNAME=signup@chat.example.com
    SMTP_PASSWORD='the-generated-password'
    ```

    - Port 465 is SSL from the first byte (Forward Email recommends it).
      The signup page is set up for 465 only. Never commit `.env`.
    - If your domain's MX records point somewhere else, replies to
      `signup@` follow those records, not Forward Email's forwarding.

## Signup with a gate

![The gated signup as nine steps, with what stops or slows a visitor](../assets/diagrams/gated-signup-trail.svg)

`SIGNUP=gated` puts a signup page on `https://join.chat.example.com`.
A visitor passes a CAPTCHA, gives an email address, clicks the link in
the email, sets up a one-time code app (TOTP, the kind a bank uses),
and lands on a page of your server where they pick a name and password.
That makes the account. The web chat (Converse.js) opens next; they log
in there with that name and password, and from then on with any chat
app on any device. Without the `web` profile a page confirms the
account instead of opening the web chat. Each email address gets one
invite. The link in the email works once, for 30 minutes; a visitor who
missed it enters the address again and starts over. Nobody can sign up
without the page.

An account from the page joins no circle: it starts with no contacts
and no group chat. To change that, add it to a circle ("Circles",
step 1).

Authentik keeps a user of its own for each email address that passed
the checks; its username is the email. That user is a signup record,
not a chat account: the chat name and password live only on the chat
server, and Authentik never learns the name. Accounts from invite
links or chat apps are not in Authentik at all. The full list of chat
accounts: `./admin.sh`, Accounts, "List accounts".

- Deleting an Authentik user keeps the chat account, and that email
  can sign up again.
- Deleting a chat account keeps the Authentik user, so that email
  still cannot sign up again.

The page is Authentik (authentik.io), started by `make deploy` beside
the chat server. Its admin pages are not reachable from the internet;
reach them by SSH tunnel ("Authentik admin pages" below).
The CAPTCHA is Cloudflare Turnstile: most visitors see no puzzle, some
tick a box.

Too many requests from one address get "429" (more than 20 a minute,
after a burst of 40); the page then shows "Response returned an error
code". Wait a minute and reload. The page's live connection has its
own budget of the same size, so its reconnects do not use up the one
for the signup steps.

Limits on the email:

- The first email of each signup always goes out. After it, "Send
  Email again" sends at most 5 more to one address in any 5 minutes,
  counted across all visitors. Further presses show "Too many account
  verification attempts. Please try again after N minutes."
- "Send Email again" asks for no new CAPTCHA, so someone who passed
  the CAPTCHA once can send 6 emails to one address at once, then
  about one a minute. Starting over with the same address needs a new
  CAPTCHA and sends one more.
- One account per email address. Starting a signup with an address
  that already finished shows "This email address has already signed
  up." A later email link for that address still lets the visitor set
  up TOTP, then ends at "No invite for this signup: it already got
  one".
- Each of those emails goes out through your email account, so a
  flood counts against any sending limit your provider has; past it,
  signup emails fail.
- Mail that claims to come from your domain but is not sent through
  your email account is refused by mail servers that check DMARC
  (`p=reject`, from "Email account for a gated signup").

Needs the email account from the section above.

1. Make a Turnstile key: Cloudflare dashboard, **Turnstile**,
   **Add widget**. The form:
    - **Widget name:** anything, e.g. `chat signup`.
    - **Hostnames:** enter `chat.example.com` (your domain). A hostname
      covers all its subdomains, `join.` included. The field takes no
      wildcard (`*`). The domain need not be a site on Cloudflare.
    - **Widget Mode:** **Managed** (selected already).
    - **Skip future security rule challenges** (pre-clearance): off.
      It works only for sites proxied through Cloudflare, and the chat
      records are "DNS only" (chapter 7).
    - **Create**. The next page shows the site key and the secret key.
      Keep it open for step 2.
    - DNS: nothing to add. The wildcard A record from chapter 7 covers
      `join.chat.example.com`.
2. On your computer, in `.env` (`make deploy` stops with
   `... missing in .env: SIGNUP=gated needs it` if one of these or the
   email lines is missing):

    ```
    SIGNUP=gated
    TURNSTILE_SITEKEY=the-site-key
    TURNSTILE_SECRET='the-secret-key'
    ```

    - Or: `./admin.sh setup`, row "Signup page with a gate". It sets
      `SIGNUP=gated` and asks for these keys and the email values.

3. `make deploy`.
    - **Expect:** `doctor: join.chat.example.com -> ` your server's
      address, `up: authentik running`, `up: signup flow applied`.
      The first run downloads Authentik: its image takes about 1.9 GB on the server's disk, the
      database image about 380 MB.
    - The certificate gets the new name on this run.
4. Open `https://join.chat.example.com` in a browser.
    - **Expect:** a page "Sign up for chat on chat.example.com" with
      the Authentik logo, the CAPTCHA, then a box for the email address.

Memory: Authentik uses about 870 MiB (server 462 MiB, worker 317 MiB,
database 90 MiB).

To turn the page off: `SIGNUP=invite` (invite links keep working) or
`SIGNUP=closed` (no new accounts at all) in `.env` and `make deploy`; `make up` stops Authentik's containers and keeps its data.

## Self-hosted CAPTCHA: Cap instead of Turnstile

Turnstile sends each visitor's check to Cloudflare.
[Cap](https://trycap.dev) runs on your server instead: a proof-of-work
check, no account anywhere. Authentik (2026.11) supports it
([Authentik's captcha stage](https://docs.goauthentik.io/add-secure-apps/flows-stages/stages/captcha/)).
It is a manual change to four files of this repo; Turnstile above stays
the default, and `./admin.sh setup` knows nothing about Cap.

| | Turnstile (default) | Cap |
|---|---|---|
| Runs on | Cloudflare | Your server: containers `cap` and `cap-valkey` |
| Account | Cloudflare | None. Its dashboard is on the server's port 3001, by SSH tunnel |
| Visitors' browsers also load | Cloudflare's script | The solver (WASM) from `cdn.jsdelivr.net`: Authentik's page has no setting to load it from your server |
| Memory | Nothing on the server | About 60 MiB idle (`cap` 53 MiB, `cap-valkey` 4 MiB, measured) |
| `./admin.sh setup`, row 6 check | Works | Reports the Turnstile secret as refused: expected, ignore it |
| Tested for this guide | End to end | Each piece: the containers, the routes on `join.`, the check from Authentik to Cap. Not the signup page in a browser |

| File | Change |
|---|---|
| `.env` | `CAP_ADMIN_KEY`. `TURNSTILE_SITEKEY` and `TURNSTILE_SECRET` hold Cap's site key and secret |
| `Makefile` | Copy `CAP_ADMIN_KEY` to the server, require it with `SIGNUP=gated`, start and stop Cap with the signup page, back up Cap's data |
| `compose.yaml` | Two services: `cap` and `cap-valkey` |
| `services/edge/nginx.conf.template` | Cap's widget and its two calls on `join.chat.example.com` |
| `services/signup/signup.yaml` | The CAPTCHA stage points at Cap |
| DNS, certificate | Nothing: `join.` has both already |

Your edits sit in files this repo tracks: a `git pull` of a newer
version can conflict with them. Keep a copy: `git diff > cap.patch`.

1. In `.env` on your computer, add a dashboard password of 48
   characters (`openssl rand -hex 24` makes one). Until step 7,
   `make deploy` needs the two Turnstile lines: if you have no keys
   yet, use `pending`.

    ```
    CAP_ADMIN_KEY=the-48-characters
    TURNSTILE_SITEKEY=pending
    TURNSTILE_SECRET='pending'
    ```

2. In the repo folder, add `CAP_ADMIN_KEY` to the keys
   `make deploy` copies to the server and requires with
   `SIGNUP=gated`, Cap's two containers to the signup containers it
   starts and stops, and Cap's data folder to the backups:

    ```
    sed -i 's/^\(STACK_KEYS := \$(STACK_KEYS)|SMTP_HOST.*TURNSTILE_SECRET\)$/\1|CAP_ADMIN_KEY/; s/^\(\t@for k in \$(if \$(GATED),SMTP_HOST .*TURNSTILE_SECRET\)); do \\$/\1 CAP_ADMIN_KEY); do \\/; s/^\(SIGNUP_SVCS := authentik-db authentik-server authentik-worker\)$/\1 cap-valkey cap/; s/^\(BACKUP_DIRS := prosody-data .* signup-secrets\)$/\1 signup-cap-valkey/' Makefile
    ```

    - **Expect:** `git diff Makefile` shows 4 changed lines:
      `CAP_ADMIN_KEY` added to `STACK_KEYS` and to the `for k in`
      line, `cap-valkey cap` to `SIGNUP_SVCS`, `signup-cap-valkey` to
      `BACKUP_DIRS`.
3. In `compose.yaml`, paste these two services above the line
   `  coturn:`:

    ```yaml
      cap:
        image: tiago2/cap:4
        labels: ["wud.tag.include=^4$$", "wud.watch.digest=true"]
        profiles: [signup]
        restart: unless-stopped
        depends_on:
          cap-valkey:
            condition: service_healthy
        environment:
          ADMIN_KEY: ${CAP_ADMIN_KEY:-}
          VALKEY_URL: redis://cap-valkey:6379
          ENABLE_ASSETS_SERVER: "true"
          RATELIMIT_IP_HEADER: X-Forwarded-For
        networks:
          default:
            aliases: ["${DOMAIN}.cap"]
        # Dashboard: the server's own loopback only, reached by SSH tunnel.
        ports:
          - "127.0.0.1:3001:3000"

      cap-valkey:
        image: valkey/valkey:9-alpine
        labels: ["wud.tag.include=^9-alpine$$", "wud.watch.digest=true"]
        profiles: [signup]
        restart: unless-stopped
        command: valkey-server --appendonly yes --appendfsync everysec --save 60 1 --maxmemory-policy noeviction --loglevel warning
        healthcheck:
          test: ["CMD", "valkey-cli", "ping"]
          interval: 5s
          timeout: 3s
          retries: 5
        volumes:
          - ./data/signup-cap-valkey:/data
    ```

4. In `services/edge/nginx.conf.template`, in the `server`
   block with `server_name join.${DOMAIN};`, add a line under
   `set $authentik ${DOMAIN}.authentik:9000;`:

    ```
            set $cap ${DOMAIN}.cap:3000;
    ```

    and these two blocks under the `location /static/ { ... }` block:

    ```
            location /assets/ {
                limit_req zone=signup burst=40 nodelay;
                proxy_pass http://$cap;
            }
            location ~ ^/[0-9a-f]+/(challenge|redeem)$ {
                limit_req zone=signup burst=40 nodelay;
                proxy_pass http://$cap;
            }
    ```

5. In `services/signup/signup.yaml`, in the entry
   `name: signup-captcha`, replace the lines from `public_key:` to
   `interactive: true` with:

    ```yaml
          public_key: !Format ["https://join.%s/%s/", !Env DOMAIN, !Env TURNSTILE_SITEKEY]
          private_key: !Env TURNSTILE_SECRET
          js_url: !Format ["https://join.%s/assets/widget.js", !Env DOMAIN]
          api_url: !Format ["http://cap:3000/%s/siteverify", !Env TURNSTILE_SITEKEY]
          request_content_type: application/json
          interactive: true
    ```

    Authentik checks the answer with Cap inside the server
    (`http://cap:3000`); the check is not reachable from the internet.
6. `make deploy`.
    - **Expect:** the `up:` lines as before; the container count
      includes `cap` and `cap-valkey`.
7. Make Cap's site key. On your computer, in the repo folder,
   open a tunnel to Cap's dashboard:

    ```
    ssh -i deploy/.cache/ssh/id_ed25519 -N -L 3001:127.0.0.1:3001 debian@203.0.113.10
    ```

    - Not on Oracle: the login from `SERVER_SSH` in `.env` instead of
      `debian@203.0.113.10` (chapter 8, step 1).
    - Open `http://127.0.0.1:3001`, sign in with `CAP_ADMIN_KEY` and
      create a site key. Its **Settings**, **Add Cap to your site**,
      show the site key and the secret
      ([Cap's guide](https://trycap.dev/guide/standalone/)).
    - Put them in `.env` in place of `pending`, then `make deploy`.
8. **Check:** on your computer,
   `curl -s -o /dev/null -w '%{http_code}\n' https://join.chat.example.com/assets/widget.js`
   prints `200`. Open `https://join.chat.example.com`: Cap's box is
   where the Turnstile box was.

Back to Turnstile: first remove Cap's containers, on the server:
`cd xmpp-megabox && docker compose rm -sf cap cap-valkey`. Then undo
the four file edits (`git diff` lists them), put Turnstile keys in
`.env`, `make deploy`.

## Authentik admin pages (SSH tunnel)

With `SIGNUP=gated`, Authentik's admin pages are on the server's port
9000, open only to the server itself (`127.0.0.1`). From the internet,
port 9000 gets no answer. The signup page stays on port 443.

How the tunnel works:

- `ssh -L 9000:127.0.0.1:9000` opens port 9000 on your computer.
- What your browser sends to `localhost:9000` travels inside the SSH
  connection, encrypted, and the server hands it to its own port 9000.
  The address is `http://`: the tunnel already encrypts it.
- Only someone who can log in to the server with SSH (the key from chapter
  6) gets there. The server allows this kind of tunnel only (`-L`);
  tunnels the other way (`-R`) are refused.
- Ctrl+C in the ssh window closes the tunnel and the port on your
  computer.

1. Get the command: on the server, `./admin.sh`, Server,
   "Authentik admin (SSH tunnel)". It prints it with your server's
   address. Or type it, on your computer in the repo folder:

    ```
    ssh -i deploy/.cache/ssh/id_ed25519 -N -L 9000:127.0.0.1:9000 debian@203.0.113.10
    ```

    - **Expect:** no output; the command keeps running, which looks
      stuck: that is the tunnel. Leave that window open.
    - Not on Oracle: the login from `SERVER_SSH` in `.env` instead of
      `debian@203.0.113.10` (chapter 8, step 1).
    - **If** it asks `debian@203.0.113.10's password:`, ssh did not
      find the key: its path starts at the repo folder, so `cd` there
      and run it again. The key is `deploy/.cache/ssh/id_ed25519`;
      the `.pem` files in `~/.oci` are Oracle API keys and do not log
      in. A password also logs in (Oracle: the SSH password from
      chapter 6; your own server: that login's password). On Oracle,
      5 wrong ones within 10 minutes and fail2ban blocks your address
      for 10 minutes.
    - **If** `bind [127.0.0.1]:9000: Address already in use`: another
      program uses port 9000 on your computer. Pick another number on
      the left, `-L 9001:127.0.0.1:9000`, and use `localhost:9001`
      below.
2. The first time only, open `http://localhost:9000/`.
    - **Expect:** "Welcome to authentik!", a form with Email,
      Password, Password (repeat) and Base URL. The account is
      `akadmin`, Authentik's admin.
    - Base URL: replace the address it fills in with
      `https://join.chat.example.com`, where the page is reachable.
    - Keep the password in a password manager. Opening
      `/if/flow/initial-setup/` directly shows "Access the authentik
      setup by navigating to" the start page: use the start page.
3. Open `http://localhost:9000/if/admin/` and log in as
   `akadmin`.
4. Ctrl+C in the ssh window when you are done.

## Check

- The link from `make invite` makes an account in a browser or an app.
  The new account has the default circle's members as contacts and its
  group chat.
- A phone app with the screen off gets a notification for a new
  message.
- With `SIGNUP=gated`: step 4's page shows the CAPTCHA.
- With `SIGNUP=gated`: through the tunnel, `http://localhost:9000/if/admin/`
  shows Authentik's login; `http://203.0.113.10:9000` gets no answer.

Next: [12. Voice and video calls](12-calls.md).
