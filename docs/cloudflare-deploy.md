# Cloudflare Pages deploy — The Land Unclocked

Static marketing site for Cloudflare Pages project **`the-land-unclocked`**.  
Product title spelling: **Unclocked**. GitHub repo: [`robdabell/the-land-unclocked`](https://github.com/robdabell/the-land-unclocked) (renamed from the earlier `unlocked` slug).

## Canonical sources

| Location | Path |
|----------|------|
| **Store (this Project)** | `/cursor/stores/bc-c9eb64dc-d35c-4725-bbb8-81134fdb42ab/docs/site/the-land-unclocked/` |
| **GitHub (Pages root)** | `site/` in `robdabell/the-land-unclocked` |

Both trees should match: `index.html`, `styles.css`, `main.js`, `assets/logo-plateau-emblem.jpg`.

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

## Notes

- No build step, no env vars required for the marketing page
- Google Fonts load from `fonts.googleapis.com` / `fonts.gstatic.com` — allow egress if a Content Security Policy is added later
- Wishlist form stores emails in `localStorage` only until a real backend exists
- Demo CTA stays disabled until a playable build URL is ready — do not invent an itch link
