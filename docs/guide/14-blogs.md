---
title: Blog and communities at you@yourdomain
description: A blog for every account, comments and likes from any server, communities, and Movim in a browser.
type: how-to
---

# 14. Blog and communities at `you@yourdomain`

Starts from: `make deploy` ends without an error (chapter 13).
Time: about 5 minutes.
Cost: nothing.

Covers: a blog for every account, comments and likes from people on
any server, and communities (shared feeds) on your server.

## What you get

- **Blog:** every account has one, at its own address
  (`alice@chat.example.com`). Posts are for contacts only, or public.
  Contacts on any server follow it and get new posts as they come.
- **Comments and likes:** anyone who can read a post may comment on it
  or like it, from any server. Each comment carries its author's
  address.
- **Communities:** feeds that several people follow, at
  `pubsub.chat.example.com`. Only accounts on your server make them;
  anyone, on any server, follows them.
- Chat apps (chapter 8) do not show blogs. Movim, a web app on your
  server, does (below).

Needs `social` in `PROFILES` (on by default; chapter 12 shows how
`PROFILES` works) and the `pubsub.`, `comments.` and `social.` records
from chapter 7.

## Movim: blogs in a browser

`make deploy` runs Movim at `https://social.chat.example.com/` (your
domain). It reaches your server over port 443 only, like the web chat in
chapter 13.

1. Open `https://social.chat.example.com/` in a browser, log in
   with an address and password from chapter 8.
    - **Expect:** Movim asks whether your profile is public.
2. To let people without an account read your public posts,
   answer yes, or later turn on **Public profile** in Movim's
   Configuration. Then write a post and mark it public.
    - **Expect:** `https://social.chat.example.com/blog/you@chat.example.com`
      shows it in a browser that is not logged in. Your contacts-only
      posts are not there.

- Only accounts on your server log in to your Movim. The login page
  says so: "Login with accounts from these
  servers : chat.example.com". People on other servers follow your blog
  and comment from their own server's Movim or app.
- Movim shows the newest 12 posts of a blog and cannot page back to older
  ones: Prosody does not page these lists yet (Prosody issue 1168). Other
  apps read all of them.
- Public posts are public. Contacts-only posts are readable by whoever
  runs the server.
- Turn it off: leave `social` out of `PROFILES` in `.env`, then run `make
  deploy`. Movim stops and `https://social.chat.example.com/` answers 502
  (Bad Gateway); posts stay in its database for when you turn it on
  again.

## Check

- `make deploy` shows `up: movim running, login only for
  chat.example.com`.
- `https://social.chat.example.com/` logs in with an account from
  chapter 8. A post from one account shows up for a contact who
  follows the blog.

- **If** `doctor: pubsub.chat.example.com resolves to 'nothing'` (or
  `comments.`, `social.`): add the record from chapter 7, wait a few
  minutes, run `make deploy` again.

Next: [15. Group calls](15-group-calls.md).
