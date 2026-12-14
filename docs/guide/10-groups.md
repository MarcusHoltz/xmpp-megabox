---
title: Groups, encryption and files
description: How files are stored and limited, and how browser apps find the server.
type: how-to
---

# 10. Groups, encryption and files

Starts from: you chat with someone on another server (chapter 9).
Time: about 5 minutes.
Cost: nothing.

## Files

Your server keeps the photos, voice notes and files people send, at
`https://upload.chat.example.com/`, and deletes each one after the
`RETENTION` time in `.env` (default 2 weeks). With OMEMO on, the app
encrypts a file before sending it: the server stores only scrambled
data.

- Biggest file: `UPLOAD_MAX_MB` in `.env`, default 100 (MiB). The server
  allows 16 bytes more, the space OMEMO adds to an encrypted file.
- Each person can send 10 times that per day (Prosody's default).
- All files together: `UPLOAD_TOTAL_GB` in `.env`, default 50 (GiB), a
  whole number. Keep it below your server's free disk space (`df -h /`
  on the server). `UPLOAD_TOTAL_GB=0` turns the cap off.
- When the total is reached, every new upload is refused until older
  files expire; the app shows an error such as "Server global storage
  quota reached". Every file not yet expired counts, including files
  sent before you set the cap, and a file counts from the moment the
  app asks to send it.

`RETENTION` sets one period for everything stored: files, message
history, group-room history, and the server's logs. The server deletes anything older than
that period; there is no separate grace period for messages or room
logs.

## Steps

1. To change the limit, set `UPLOAD_MAX_MB=` in `.env` on your
   computer, then run `make deploy`. Then on the server:

    ```
    cd xmpp-megabox
    docker compose exec prosody prosodyctl shell config get \
      upload.chat.example.com http_file_share_size_limit
    ```

    - **Expect:** `OK: 104857616` for 100 (the limit in bytes:
      `UPLOAD_MAX_MB` x 1048576 + 16).
2. To change the total, set `UPLOAD_TOTAL_GB=` in `.env` on
   your computer, then run `make deploy`. Then on the server:

    ```
    cd xmpp-megabox
    docker compose exec prosody prosodyctl shell config get \
      upload.chat.example.com http_file_share_global_quota
    ```

    - **Expect:** `OK: 53687091200` for 50 (the total in bytes:
      `UPLOAD_TOTAL_GB` x 1073741824), or `OK: nil` for 0.
    - **If** an app cannot send a file: check the wildcard A record
      `*.chat.example.com` from chapter 7.

## Web apps find your server

Chat apps that run in a browser (Movim, Converse.js) cannot use the
normal chat ports. They ask `https://chat.example.com/.well-known/host-meta`
for the way in and get two web addresses, both on port 443:

- `wss://chat.example.com/xmpp-websocket` (WebSocket, preferred)
- `https://chat.example.com/http-bind` (BOSH, older apps)

1. On your computer, check what web apps see:

    ```
    curl -s https://chat.example.com/.well-known/host-meta
    ```

    - **Expect:** one line with both addresses:
      `<Link href='https://chat.example.com/http-bind' ...` and
      `<Link href='wss://chat.example.com/xmpp-websocket' ...`.
    - Your own WebSocket program (not a browser) must send ALPN
      `http/1.1` in its TLS handshake, as browsers do. Without it, port
      443 hands it to the chat app port and the WebSocket fails with
      `did not receive a valid HTTP response`.

## Encryption in group chats

- OMEMO works in a private group chat that shows members' addresses
  (members-only). A circle's group chat is one (chapter 11).
- OMEMO comes in two versions that cannot read each other. A message
  sent from an OMEMO 1 app is locked for the members' OMEMO 1 devices
  only; a member with only an OMEMO 2 app cannot read it, and the
  other way round. [Thunderbird OMEMO](https://github.com/precisioncrab/thunderbird-omemo) does not encrypt in group chats.
  Which app speaks which: [OMEMO 1 and OMEMO 2](omemo.md).

## Check

An app sends a picture to another account and it arrives. The
host-meta check above lists both web addresses.

Next: [11. Invite friends, phones and push](11-invites.md).
