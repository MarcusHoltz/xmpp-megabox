# services/edge/anubis-img

Images on the Anubis challenge page, served by `edge` in place of
Anubis's own. Mounted at `/etc/nginx/anubis-img`.

| File | Shown when |
|---|---|
| `pensive.webp` | the check is running |
| `happy.webp` | the check passed |
| `reject.webp` | the request is denied |

nginx answers `/.within.website/x/cmd/anubis/static/img/<name>.webp`
from here, only for these three names
([`nginx.conf.template`](../nginx.conf.template)). Replace a file with
another `.webp` of the same name to change it. Policy:
[`services/anubis/`](../../anubis/).
