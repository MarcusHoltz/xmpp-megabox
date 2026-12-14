---
title: Discord
description: Your Discord channels and direct messages in your XMPP app, through slidcord.
type: how-to
---

# Discord

Starts from: `discord` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `discord` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: slidcord (slidge), at `discord.chat.example.com`.

Your token gives full control of your Discord account, and the
gateway keeps it on the server. Type it only into the sign-up form,
never into a chat or a ticket. The token ends when the browser session
it came from is signed out ("Known problems"); then get a new one and
register again.

## Before you start

Its docs warn: "Discord is actively fighting alternative clients such
as slidcord", with the same advice as WhatsApp's (two-factor sign-in on
the account, normal traffic from the server's IP address). Discord may
lock an account it catches; the risk is yours.

## Get your Discord token

The gateway signs in with your account's token, the value your browser
sends to Discord with every request. In a web browser on your computer
(the Discord desktop app has its developer tools turned off):

1. Open https://discord.com/app and sign in.
2. Open the developer tools: `Ctrl+Shift+I` or `F12` (Mac:
   `Cmd+Option+I`). Click the "Network" tab.
3. Click a different text channel than the one open, so the page
   fetches its messages.
4. In the list, click the request `messages?limit=50` (type `messages`
   in the filter box, or pick "Fetch/XHR", to find it).
5. Under "Headers", "Request Headers", copy the value of
   `Authorization`. That value is your token.
6. Close the developer tools, and stay signed in to discord.com in
   this browser: signing out ends the token.

If the page stops with "Paused in debugger" (for example in Brave): the
developer tools stopped the page, on a `debugger` call in its code or
an exception. From Chrome's
DevTools documentation; Brave is built on Chromium and has the same
developer tools:

1. Click the "Sources" tab; it shows the line where the page stopped.
2. In the "Breakpoints" pane on the right, untick "Pause on uncaught
   exceptions" and "Pause on caught exceptions".
3. If it still stops on the same line: right-click that line's number
   and pick "Never pause here".
4. Press `F8` to resume, then go back to the "Network" tab (step 3
   above).

The gateway's sign-up form links to the same method
(discord.py-self, "Authenticating": the `Authorization` header of a
request in the Network tab). Anyone with this value is you on Discord:
keep it out of chats, screenshots and files you share.

## Steps

1. Register with `discord.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** one field, "Discord token", and a link to
      https://discordpy-self.readthedocs.io/en/latest/authenticating.html
      (how to find your account's token).
2. Paste your token ("Get your Discord token", above) and send
   the form.
    - **Expect:** the form completes; in the gateway's log (`docker
      compose logs bridge-discord`), `Login success for
      you@chat.example.com` within about 2 minutes.
3. Join a channel. Your Discord server channels are not added
   to your bookmarks, so they do not appear in your app's list of group
   chats (Gajim: "My Workspace") until you join them. Group direct
   messages are added (slidcord's code).
   In Gajim: the account's menu, "Discover Services…", select
   `discord.chat.example.com`, click "Browse", select a channel, click
   "Join".
    - **Expect:** "Browse" lists every text channel of your Discord
      servers, named `<server>/<number>/<category>/<channel>` (for
      example `example/00/Text Channels/general` for `#general` on a
      Discord server named `example`). After "Join" the channel is in
      "My Workspace".
    - Other apps: the same list comes from the gateway's "👥 Groups"
      command, then "👥 List your legacy groups": each channel's name
      and address, `<channel ID>@discord.chat.example.com`. Join that
      address as a group chat.

## Known problems

- **The token stops working when its browser session is signed out.**
  Discord can sign out the browser session the token came from on its
  own (the desktop app stays signed in). After the next restart the
  gateway's sign-in fails: `401 Unauthorized`, then
  `LoginFailure('Improper token has been passed')`, and nothing from
  Discord reaches XMPP. Do not sign out of that browser session. If it
  is signed out: get a new token ("Get your Discord token"), run the
  gateway's "❌ Unregister from the gateway" command, then register
  again with the new token (the gateway offers "Register" only to
  accounts not registered).
- **Your Discord friends are not added to your contacts** at sign-in.
  The slidge version slidcord ships stops filling the contact list when
  a gateway has no history fetching for contacts, as slidcord has none
  (fixed in slidge commit `14bec90285`, "add contacts to roster on
  startup", not yet in a slidcord release). A friend added after
  sign-in is added (slidcord's code). A direct message from anyone
  appears as a chat from `<user ID>@discord.chat.example.com`.

## Check

Sign-in, in the gateway's log: `Login success for you@chat.example.com`
about 2 minutes after the form. "Browse" (step 3) lists your channels.
Messages and files go both ways in a channel and in a direct message.

Back to [21. Bridges](../21-bridges.md).
