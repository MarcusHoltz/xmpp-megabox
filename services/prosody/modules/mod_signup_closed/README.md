# mod_signup_closed

Enabled only with `SIGNUP=closed` in `.env`
([`prosody.cfg.lua`](../../prosody.cfg.lua)).

| File | What it does |
|---|---|
| `mod_signup_closed.lua` | Hooks `user-registering` and refuses every new account, from an app or the browser, with or without an invite. Reason given: "Registration on this server is closed" |

- `mod_invites_register` stays loaded, so contact invites between
  existing accounts still work.
- With `SIGNUP=closed` the config also disables `invites_register_web`.
- Guide: [11. Invites](../../../../docs/guide/11-invites.md).
