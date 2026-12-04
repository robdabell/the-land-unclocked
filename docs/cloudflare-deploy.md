# Cloudflare Pages deploy — The Land Unclocked

Static marketing site for Cloudflare Pages project **`the-land-unclocked`**.  
Product title spelling: **Unclocked**. GitHub repo: [`robdabell/the-land-unclocked`](https://github.com/robdabell/the-land-unclocked) (renamed from the earlier `unlocked` slug).

## Canonical sources

| Location | Path |
|----------|------|
| **Store (this Project)** | `/cursor/stores/bc-c9eb64dc-d35c-4725-bbb8-81134fdb42ab/docs/site/the-land-unclocked/` |
| **GitHub (Pages root)** | `site/` in `robdabell/the-land-unclocked` |

Marketing trees should match: `index.html`, `styles.css`, `main.js`, `assets/logo-plateau-emblem.jpg`.  
Playable build: `site/play/` (+ `site/_worker.js`, `site/_headers`).

## Deploy options

### A. Git-connected (preferred)

1. Cloudflare Dashboard → **Workers & Pages** → project **`the-land-unclocked`**
2. Connect to GitHub repo **`robdabell/the-land-unclocked`**
3. Settings:
   - **Production branch:** `main` (or the PR branch for preview)
   - **Build command:** _(leave empty)_
   - **Build output directory:** `site`
4. Save and deploy. Confirm the hero emblem and Cinzel/Source Serif fonts load.

### B. Direct upload

1. Same Pages project → **Create deployment** → Direct Upload
2. Upload the **contents** of the store folder `docs/site/the-land-unclocked/` (or the repo `site/` folder)
3. Confirm the preview URL

## Playable demo (`/play/`)

Stage 1 Godot 4.3 **single-threaded** HTML5 export lives under `site/play/` (`index.html`, `.js`, `.wasm`, `.pck`).

Public URL: **https://the-land-unclocked.pages.dev/play/**

Re-export (Godot 4.3+ with web templates installed):

```bash
./scripts/export-web.sh
```

`export_presets.cfg` sets **Thread Support: Off**. Do not enable threads unless you also serve COOP/COEP.

`site/play/index.wasm` / `index.js` are **gzip-precompressed** so Direct Upload stays under Pages’ per-file size limit (~25 MiB). `site/_worker.js` decompresses those two paths; the edge then applies normal transport compression once.

## Notes

- No build step, no env vars required (static marketing + static game)
- Google Fonts load from `fonts.googleapis.com` / `fonts.gstatic.com` — allow egress if a Content Security Policy is added later
- Wishlist form stores emails in `localStorage` only until a real backend exists
- Hero CTA **Play Stage 1** links to `/play/`
- Direct Upload must pass `_worker.js` (and `_headers`) as deployment form fields, not only as static files
