# Diagrams

All diagrams are draw.io files in [`docs/diagrams`](../../docs/diagrams) with a PNG export next to each.
They use draw.io's built-in Azure icons (`img/lib/azure2/...`) and the Terraform and GitHub logos
(from [Simple Icons](https://simpleicons.org), CC0).

Edit a `.drawio` file in draw.io (desktop, web or the VS Code extension) and export it to PNG with the
same name, or regenerate them all from code:

```bash
# once: draw.io viewer and Azure icons, offline (sparse clone of jgraph/drawio)
git clone --depth 1 --filter=blob:none --sparse https://github.com/jgraph/drawio.git /tmp/drawio/repo
git -C /tmp/drawio/repo sparse-checkout set --no-cone /src/main/webapp/js/viewer-static.min.js '/src/main/webapp/img/lib/azure2/*'

python3 scripts/diagrams/make.py docs/diagrams                                  # .drawio
DRAWIO_WEBAPP=/tmp/drawio/repo/src/main/webapp node scripts/diagrams/render.js docs/diagrams/*.drawio   # .png (Playwright)
```
