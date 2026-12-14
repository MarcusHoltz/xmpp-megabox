---
title: Matrix
description: Matrix rooms and direct chats as group chats in your XMPP app, through matridge.
type: how-to
---

# Matrix

Starts from: `matrix` in `BRIDGES`, `make deploy` shows `up: bridges
running:` with `matrix` (chapter 21).
Time: a few minutes.
Cost: nothing.

Gateway: matridge (slidge), at `matrix.chat.example.com`.

## What you need first

- A Matrix account: its home server's address (for example
  `https://matrix.example.org`), user name and password.

## Steps

1. Register with `matrix.chat.example.com` (chapter 21,
   "Register with a gateway").
    - **Expect:** a form "Enter your credentials" with Home Server, User
      name, Password and Device name.
2. Fill in your Matrix home server, user name and password; any
   device name (it shows in your Matrix sessions list).
    - **Expect:** the form closes without an error.
    - **If not:** an error names the problem (wrong password, home
      server not reachable from your server).
3. From Matrix, invite yourself to a room, or start a direct
   chat.
    - **Expect:** an invitation to a group chat in your app.
4. Accept (join) the invitation.
    - **Expect:** you are in the room on both sides; messages and files
      go both ways.

## How it looks

- Every Matrix room is a group chat in your app, direct chats too: a
  Matrix direct chat is a group with two people (matridge docs, "Usage":
  "everything is a MUC"). There are no 1:1 contacts.
- What you send from another Matrix app on the same account shows up in
  the room as yours.

## Check

Messages and files go both ways in the room (step 4).

## Gotchas

- When it starts, matridge sends again the invitations you have not
  answered yet; that is not a new invitation.

Back to [21. Bridges](../21-bridges.md).
