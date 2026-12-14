---
title: "Any network: port 443 and the browser"
description: Chat, files and calls on networks that allow only port 443, and the web chat in a browser.
type: how-to
---

# 13. Any network: port 443 and the browser

Starts from: `make deploy` ends without an error (chapter 12).
Time: about 5 minutes.
Cost: nothing.

Covers: networks that let only web traffic (port 443) through, and
chatting in a web browser, with no app to install.

With `GEO_COUNTRIES` set (chapter 7), 443 follows the same list:
networks outside the listed countries are closed on 443 too, for apps
and for the browser.

![How the edge splits port 443: by ALPN, then by name](../assets/diagrams/port-443-edge-routing.svg)

## Networks that allow only port 443

Some networks (hotels, offices, schools) block everything but web
traffic. Your server answers everything on port 443 too:

- Apps log in on 443 (the `_xmpps-client` SRV record from chapter 7
  points them there).
- Files go through `upload.chat.example.com` on 443.
- Calls use the relay at `turns.chat.example.com` on 443 (chapter 12).
- Group chats, invites, push and chats with other servers work as on
  any network: the app talks only to your server, on 443.

## Chat in a browser

`make deploy` puts a web chat app, Converse.js, on your server:
`https://chat.example.com/web` (your domain). Everything it needs
comes from your server; the browser loads nothing from anywhere else.
It reaches your server over port 443 only, so it works on networks that
block the chat ports.

1. Open `https://chat.example.com/web` in a browser, log
   in with the username and password from chapter 8. Typing the full
   address works too. Accounts on other servers cannot log in here.
    - **Expect:** your contacts and chats, as in the apps.
2. The invite page (chapter 11) offers it too: **Open web chat** under
   Converse.js.

- The login form has a **This is a trusted device** box, ticked by
  default. Ticked, the browser keeps your messages, open chats and
  keys, even after you log out. On a shared computer, untick it: the
  browser then keeps them only while the tab is open, and clears them
  when you log out. OMEMO encryption is off in that mode: it could not
  read older messages after a clear (Converse.js configuration docs,
  `allow_user_trust_override`, `clear_cache_on_logout`).
- The lock button under the message box turns OMEMO on and off for
  that chat: open amber lock, plain text; closed green lock,
  encrypted. On a phone it is the icon alone.
- No lock button: this browser logged in with the box unticked, so
  OMEMO is off here. Log out, log in with the box ticked, then reload
  the page once. Converse.js decides whether OMEMO is on when the page
  loads, so after an unticked login the button only comes back on the
  next reload. A new tab needs no reload.
- A message that reads "This is an OMEMO encrypted message which your
  client doesn't seem to support" is an encrypted message this browser
  cannot open. Every encrypted message carries that line in plain text
  for apps without OMEMO; the real text stays locked. It shows when:
    - this browser logged in with the box unticked (OMEMO off), or
    - the message was sent before this browser had its OMEMO keys.
      Each message is locked to the phones and computers that had keys
      when it was sent, so a new login, or one after the browser was
      cleared, cannot open older messages.

    The message is not damaged: the devices it was locked to show it
    normally.

- Converse.js speaks OMEMO 1 and OMEMO 2, and sends OMEMO 2 by
  default (OMEMO 2 since
  [Converse.js 14.0.0](https://github.com/conversejs/converse.js/releases/tag/v14.0.0)). It sends its typing notifications in OMEMO 2 too, so a
  contact in [Gajim](https://gajim.org) (OMEMO 1 only) sees "This message was encrypted with
  OMEMO2 and could not be decrypted." each time you type. Your real
  messages still arrive and read normally. Details, and which apps it
  works with: [OMEMO 1 and OMEMO 2](omemo.md).

- Unticked, a wrong password or **Log out** leaves a blank page.
  Reload it to get the login form back (Converse.js bug, upstream
  issue 3268).
- After a wrong password the box shows the full address next to the
  domain, e.g. `alice@chat.example.com` `@chat.example.com`. Retype
  only the password; the login still works.
- Turn it off: leave `web` out of `PROFILES` in `.env` (chapter 12 shows
  how `PROFILES` works), then run `make deploy`. The address then
  answers 404.

## Check

- `https://chat.example.com/web` logs in and shows your contacts.
- On a network that allows only port 443, an app logs in, sends a
  picture and makes a call.

Next: [14. Blog and communities](14-blogs.md).
