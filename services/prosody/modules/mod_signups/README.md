# mod_signups

Enabled with `SIGNUP=open` or `SIGNUP=gated` in `.env`
([`prosody.cfg.lua`](../../prosody.cfg.lua)). Not loaded with `invite`
or `closed`.

| File | What it does |
|---|---|
| `mod_signups.lua` | Tags self-signups with the secondary role `signup` and puts them in one admin-owned chat, `signups@conference.DOMAIN` |

Who counts as a self-signup:

| How the account was made | Self-signup |
|---|---|
| Signup page (`SIGNUP=gated`): Authentik makes the invite through `mod_invites_api`, invite source `api/token/...` | yes |
| Open signup (`SIGNUP=open`): app or Converse, no invite | yes |
| Admin invite (`admin.sh`, `prosodyctl invite`) | no |
| Circle invite, contact invite | no |
| `prosodyctl adduser` | no |

On each self-signup:

- Secondary role `signup` is added. The primary role stays
  `prosody:registered`. The role grants nothing; it marks where the
  account came from.
- Account becomes `member` of `signups@conference.DOMAIN`.
- Bookmark with autojoin is written, so apps show and join the chat.

At each start:

- Makes the chat if missing: name "Signups", members-only, not public,
  persistent, members cannot invite.
- Every admin (`ADMINS` line, roles `prosody:admin`/`prosody:operator`)
  becomes `owner`. No bookmark, so admins are not in the chat and
  members do not see them. An admin removed from `ADMINS` stays owner
  until removed in an app.
- A signup while the chat is missing makes it again at once, without
  owners until the next start.

Checks (`prosodyctl shell`):

    > muc affiliations signups@conference.DOMAIN
    > local um = require 'prosody.core.usermanager'; return table.concat(um.get_users_with_role('signup', 'DOMAIN'), ' ')

- `custom_roles = { { name = "signup" } }` is set at every `SIGNUP`
  value, so the role stays valid after a switch to `invite` or `closed`.
- Moderation without an owner: `./admin.sh`, Group chats, the five
  signups chat rows (post, kick, ban, unban, topic).
- Guide: [11. Invites](../../../../docs/guide/11-invites.md).
