# docs

The guide. Read it here on GitHub or as a website built by
[`website/`](website/). Start: [`index.md`](index.md).

| Path | What it holds |
|---|---|
| `index.md` | Start here: the routes through the guide |
| [`guide/`](guide/) | The numbered chapters and the helper cheat sheet |
| [`assets/`](assets/) | Diagrams, logo, fonts, site CSS |
| [`website/`](website/) | mkdocs config and preview containers |

- Page order on the website: `nav` in
  [`website/mkdocs.yml`](website/mkdocs.yml). A new page must be added
  there, or the strict build fails.
- `README.md` files in this tree are for GitHub only; the website
  excludes them (`exclude_docs`).
