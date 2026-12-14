---
title: "First chat: accounts and apps"
description: Make the first accounts on the server and chat between a phone and a desktop.
type: tutorial
---

# 8. First chat: accounts and apps

Starts from: `make deploy` ends without an error (chapter 7).
Time: about 10 minutes.
Cost: nothing with F-Droid and Gajim. Conversations is paid on Google
Play; the F-Droid build is the same app, free.

Your chat address looks like an email address: `alice@chat.example.com`.
Anyone with an address on any XMPP server can chat with it.

- **OMEMO**: end-to-end encryption. Only the phones and computers of the
  people in the chat can read the messages, not the server. It comes in
  two versions, OMEMO 1 and OMEMO 2, and apps that speak different
  versions cannot read each other. Gajim speaks OMEMO 1 only. **Stick
  with OMEMO 1 and do not set up OMEMO 2**: one OMEMO 2 login leaves a
  key on your account that some apps then use instead. Before you pick
  apps for other people: [OMEMO 1 and OMEMO 2](omemo.md).
- **TLS 1.3**: encrypts the connection from an app or a browser to the
  server. The server accepts nothing older, so an app or browser from
  before about 2018 cannot log in or open the web pages.

## Steps

1. On your computer, in the repo folder, log in to the server
   (use your server IP):

    ```
    ssh -i deploy/.cache/ssh/id_ed25519 debian@203.0.113.10
    ```

    - **Expect:** a prompt like `debian@...:~$`.
    - Not on Oracle (chapter 19): use the login from `SERVER_SSH` in
      `.env` instead of `debian@203.0.113.10`, for example
      `ssh -i deploy/.cache/ssh/id_ed25519 you@203.0.113.7`.
    - **If not:** `Permission denied`: run it from the repo folder, where
      Setup made the key.

2. Make an account for yourself:

    ```
    cd xmpp-megabox && docker compose exec prosody prosodyctl adduser alice@chat.example.com
    ```

    - **Expect:** `Enter new password:` and `Retype new password:` (the
      password does not show as you type), then
      `OK: Created alice@chat.example.com with role 'prosody:member'`.
    - The account named `admin@` (your domain) is the server admin. Make
      it the same way if you want it.

3. Repeat step 2 for a second person, for example
   `bob@chat.example.com`. Then type `exit`.

4. On Android, install **Conversations** (F-Droid, free;
   or Google Play, paid). Choose to use an existing account and enter the address and
   password from step 2.
    - **Expect:** the account shows as online.

5. On the desktop, install **Gajim** (gajim.org). Add an existing
   account with the address and password from step 3.
    - **Expect:** the account shows as online.

6. In one app, add the other address as a contact and send a
   message.
    - **Expect:** the other app shows the message. Each sees the other
      online.

7. In the chat, turn on OMEMO encryption if it is not already on,
   and send a message. Then start a video call.
    - **Expect:** the encrypted message arrives; the call rings on the
      other device and connects.
    - **If not (message):** the app you write in says "No devices found
      to encrypt this message to", or the other shows "This message was
      encrypted with OMEMO2 and could not be decrypted.", or nothing
      arrives: the two apps speak different OMEMO versions. Which app
      speaks which, and what to do: [OMEMO 1 and OMEMO 2](omemo.md).
    - **If not (call):** Gajim has no calls; use another app (chapter
      12 lists them). In other apps: chapter 12, the relay for calls.

## In a browser

No app on a computer: chapter 13 has a web chat on your server.

## Group chats and the room list

- Group chats live on `conference.chat.example.com`. Apps find it by
  service discovery on your server address (in Gajim: Discover
  Services).
- The room list shows only rooms marked **public** in their settings.
  New rooms start hidden (`muc_room_default_public = false`); people
  join them by invitation or by the room address.
- To list a room: in the room settings, turn on the public option.

## Remove an account

On the server, in `xmpp-megabox`:

```
docker compose exec prosody prosodyctl deluser bob@chat.example.com
```

Expect: `OK: User deleted`. The name stays reserved, so nobody can pose
as that person, once you run the reload that chapter 22 explains (until
then Prosody keeps an old answer). "Delete an
account" in `./admin.sh` (chapter 22) does both.

## Check

Two accounts on your server chat in Conversations and Gajim.

Next: [9. Talk to other servers](09-federation.md).
