---
title: Talk to other servers
description: Check that other XMPP servers reach yours, and chat with a user on another server.
type: tutorial
---

# 9. Talk to other servers

Starts from: two accounts on your server chat in Conversations and Gajim
(chapter 8).
Time: about 10 minutes.
Cost: nothing.

- **Federation**: your server talks to other XMPP servers, so your users
  can chat with people whose address ends in another domain. It is on
  from the start; this chapter checks it.

**Off:** `FEDERATION=off` in `.env`, then `make deploy`, stops all
contact with other servers. Accounts here chat only with each other:
apps cannot add addresses on other domains, and other servers cannot
reach yours. The front page follows the setting.

Connections between servers are encrypted (TLS 1.2 or 1.3, whichever
the other server offers) and each server proves its name with its
certificate. Apps and browsers must use TLS 1.3 (chapter 8); servers
may use 1.2 so that older servers can still reach yours. Both offer
the post-quantum key exchange `X25519MLKEM768` when the other side
has it.

With `GEO_COUNTRIES` set (chapter 7), only servers in the listed
countries can connect to yours. Yours still connects out to any
server; a server abroad that sends its replies back over that same
connection works, one that opens its own connection to yours is
dropped. Chat with people on servers abroad is not supported. The
outside check in step 1 fails too when `observe.jabber.network` is
outside the list.

## Steps

1. Log in to the server (chapter 8, step 1; not on Oracle, your
   `SERVER_SSH` login) and run the outside check (it asks
   `observe.jabber.network` to connect to you):

    ```
    ssh -i deploy/.cache/ssh/id_ed25519 debian@203.0.113.10
    cd xmpp-megabox && docker compose exec prosody prosodyctl check connectivity
    ```

    - **Expect:**

      ```
      Checking external connectivity for conference.chat.example.com via observe.jabber.network
        xmpp-server: Works
        xmpps-server: Works

      Checking external connectivity for upload.chat.example.com via observe.jabber.network
        xmpp-server: Works
        xmpps-server: Check service failed to establish (secure) connection

      Checking external connectivity for chat.example.com via observe.jabber.network
        xmpp-client: Works
        xmpps-client: Works
        xmpp-server: Works
        xmpps-server: Works
      ...
      Problems found, see above.
      ```

    - `xmpp-server: Works` means other servers reach you; the two client
      lines mean apps reach you on port 5222 and on 443.
    - The one failed line for `upload.` is expected, so the check always
      ends with `Problems found`. No other server talks to `upload.`;
      it is the web address for files (chapter 10), and it keeps port 443
      for that.
    - The check's `xmpps-server: Works` for your main name is not proof:
      the checker does not say it is a server (no ALPN), so it reaches
      the app port. Real servers say so and reach the server port.
    - **If** `conference.` shows `xmpps-server` failed: the
      `_xmpps-server._tcp.conference` record from chapter 7 is missing or
      new (up to 30 minutes).
    - **If** only `xmpps-client` fails: the `_xmpps-client._tcp` record
      from chapter 7 is missing. Apps still work on 5222.
    - **If** `xmpp-server` fails: check the `_xmpp-server._tcp` record from
      chapter 7, then run the check again.

2. In Conversations or Gajim, add a contact on another server:
   a friend's address, or a free account you make on a public server
   such as `xmpp.party`. Send a message both ways.
    - **Expect:** both sides see each other online and get the messages.
    - **If** the first message from the other server never arrives: your
      server turns away messages from strangers on servers that
      `xmppbl.org` lists as spam sources (the sender gets "Rejected as
      spam. Your server is listed as a known source of spam."). Send the
      first message from your side, or add the contact; after that their
      messages arrive. `xmpp.party` is on that list.
    - **If** plain messages arrive but encrypted ones do not ("No
      devices found to encrypt this message to", "could not be
      decrypted", or nothing shows): the other person's app speaks the
      other OMEMO version. Ask them to use an OMEMO 1 app:
      [OMEMO 1 and OMEMO 2](omemo.md).

3. With that contact, join a group chat on their server (its
   address ends in their `conference.` name, for example
   `room@conference.xmpp.party`), and invite them into one on yours
   (`room@conference.chat.example.com`).
    - **Expect:** both of you see each other's messages in both rooms.
    - Between two servers set up with this guide, messages and group
      chats go both ways over port 443. With 443 blocked between the
      two servers, they go over 5269.

4. **Optional:** on your computer, in the repo folder, check the
   encryption on your server:

    ```
    docker compose --profile tools run --rm tls-check chat.example.com:443
    ```

    - **Expect:** after a few minutes, `Overall Grade A+`, and no line
      with `NOT ok` or `VULNERABLE`.
    - Port 443 carries chat and web: the tool's plain connections reach
      Prosody, its `h2, http/1.1` line comes from the web side. Both use
      the same certificate.
    - The same check on 5222 or 5269 reports grade T: the tool caps every
      port that starts unencrypted and then switches to TLS, which is how
      XMPP works on those ports.

## Check

You chat with someone whose address is on another server, in a
message and in a group chat on each server.

Next: [10. Groups, encryption and files](10-groups.md).
