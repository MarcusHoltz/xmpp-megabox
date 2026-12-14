# docs/website

Builds the guide in [`docs/`](../) into a website with mkdocs-material.
This folder is excluded from the site itself.

| File | What it does |
|---|---|
| `mkdocs.yml` | Site config: `docs_dir` is `docs/`, output `site/` at the repo root, theme, `nav` (page order), strict link checks, `exclude_docs` |
| `compose.yaml` | Three services, all image `squidfunk/mkdocs-material`, repo root mounted at `/docs` |

Services:

| Service | Command | What it does |
|---|---|---|
| `serve` | `docker compose up serve` | Live preview at `http://127.0.0.1:8018` |
| `build` | `docker compose --profile build run --rm build` | Strict build into `site/` |
| `static` | `docker compose --profile static up static` | Serves the built `site/` at `http://127.0.0.1:8018` |

Run them from this folder.

Values:

- `SITE_URL`: the site's public URL, set by the Pages pipelines
  ([`.github/workflows/docs.yml`](../../.github/workflows/docs.yml),
  [`.gitlab-ci.yml`](../../.gitlab-ci.yml)); empty for local previews.
- `UID`, `GID`: owner of the files written to `site/`, default 1000.

A page missing from `nav` or a broken link fails the strict build
([`.github/workflows/check.yml`](../../.github/workflows/check.yml)
runs it on every push).
