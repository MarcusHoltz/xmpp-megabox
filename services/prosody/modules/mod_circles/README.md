# mod_circles

Circles: groups whose members are each other's contacts and share one
group chat. Built on `mod_groups_internal` (prosody-modules). Enabled in
every setup ([`prosody.cfg.lua`](../../prosody.cfg.lua)).

| File | What it does |
|---|---|
| `mod_circles.lua` | Makes the `default` circle at start, adds it to admin invites, and adds the shell commands below |

Behaviour:

- At start, makes circle `default` (named after the domain) if missing.
- An invite made by an admin (role `prosody:admin` or
  `prosody:operator`) puts the new account in `default`, unless the
  invite already names groups.

Shell commands (`prosodyctl shell circle <cmd> DOMAIN ...`):

| Command | Arguments | What it does |
|---|---|---|
| `list` | | Every circle: id, name, member count |
| `members` | `id` | Members, one address per line |
| `create` | `id name` | New circle with one chat; the name is fixed |
| `delete` | `id` | Deletes circle and chat; members keep their contacts |
| `add` | `id user` | Adds a local account |
| `add_all` | `id` | Adds every account of the domain |
| `remove` | `id user` | Removes an account; contacts stay |

- Used by the Circles section of [`admin.sh`](../../../../admin.sh)
  (`s_circles`) and its account and invite rows (`--group ID`).
- Guide: [11. Invites](../../../../docs/guide/11-invites.md),
  [Helper cheat sheet](../../../../docs/guide/helper-cheat-sheet.md).
