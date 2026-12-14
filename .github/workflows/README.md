# .github/workflows

GitHub Actions. Neither workflow needs secrets.

| File | Runs on | What it does |
|---|---|---|
| `check.yml` | every push and pull request | shellcheck on the shell scripts, `docker compose config` against `.env.example`, `make doctor`, strict guide build, builds the `deploy/` and `deploy/ansible/` images, Ansible syntax check, `tofu validate` |
| `docs.yml` | manual: Actions > Docs > Run workflow | Builds the guide with mkdocs-material, publishes it to GitHub Pages |

- `docs.yml` sets `SITE_URL`, read by [`docs/website/mkdocs.yml`](../../docs/website/mkdocs.yml).
- Pages setup steps: comments at the top of `docs.yml`.
- GitLab Pages counterpart: [`.gitlab-ci.yml`](../../.gitlab-ci.yml).
