# deploy

Makes and hardens the server. Runs on your computer, in Docker. `make`
calls it (`DEPLOY` in [`Makefile`](../Makefile)); you do not run these
files by hand.

| File | What it does |
|---|---|
| `compose.yaml` | Tool containers: `runner` (OpenTofu), `age` (backup encryption), `oci` (Oracle CLI, used by `./admin.sh setup`), `ansible`, `lego` (DNS provider check) |
| `Dockerfile` | Image `xmpp-megabox/deploy`: OpenTofu, ssh, openssl, age, curl. Used by `runner` and `age` |
| `versions.tf` | OpenTofu and Oracle provider versions, provider login |
| `variables.tf` | Inputs (table below) |
| `main.tf` | Oracle resources: Debian 13 image upload, network, security list (firewall), the A1 server with cloud-init |
| `outputs.tf` | `public_ip` of the server |
| `.terraform.lock.hcl` | Provider checksums (tracked on purpose) |
| [`ansible/`](ansible/) | Host hardening, firewall, Docker |

Variables, set from `.env` by `compose.yaml` as `TF_VAR_*`:

| Variable | `.env` key | Default |
|---|---|---|
| `tenancy_ocid` | `OCI_TENANCY` | |
| `user_ocid` | `OCI_USER` | |
| `fingerprint` | `OCI_FINGERPRINT` | |
| `private_key_path` | `OCI_KEY_FILE` | |
| `region` | `OCI_REGION` | |
| `ssh_password_hash` | `SSH_PASSWORD_HASH` | |
| `ad_index` | `OCI_AD_INDEX` | `0` |
| `ssh_public_key_file` | | `/work/.cache/ssh/id_ed25519.pub` |
| `ocpus`, `memory_gb`, `boot_gb` | | `2`, `12`, `100` |
| `image_file` | | Debian 13 arm64 qcow2, read from `.cache/images/` |

Open ports (`locals` in `main.tf`): TCP 22, 443, 3478, 5222, 5269, 5349;
UDP 3478; UDP 49152-65535 (call relay, same range as
[`services/coturn/turnserver.conf`](../services/coturn/turnserver.conf)).

Made here, not in git: `.cache/` (deploy SSH key, known_hosts, Ansible
inventory, plugin and image caches), `terraform.tfstate`,
`oracle.auto.tfvars`.

Guide: [5. Oracle API key](../docs/guide/05-oci-api-key.md),
[6. Create the server](../docs/guide/06-create-server.md),
[7. make deploy](../docs/guide/07-deploy.md).
