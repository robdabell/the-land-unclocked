# The Land Unclocked

Feel-faithful **inspired remake** of a classic isometric lost-world expedition fantasy — new names, art, and canyon layout. **Stage 1 vertical slice** in **Godot 4.3+** (GDScript).

Repo: [`robdabell/the-land-unclocked`](https://github.com/robdabell/the-land-unclocked)

Original commercial assets and exact maps are **not** used or copied.

## What this slice includes

1. Isometric canyon crash-site opening (wreck + sand)
2. Four party members (Mira, Calder, Wren, Joss) — control one, others follow; switch with `Tab` or `1–4`
3. Walk the isometric world and pick up food (shared ration)
4. Cross one rickety bridge over a chasm
5. One ridge-beast hazard that damages on contact (take the rocky detour)
6. Minimal HUD: selected character, hunger/health, day marker, objective
7. Clear exit: reach the blue canyon-mouth marker after the bridge

## Open & run (Godot 4)

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build is fine).
2. In Godot: **Import** → select this folder’s `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). Main scene is `scenes/main.tscn`.

## Tests (GUT, headless)

Unit + product-intent tests live under [`tests/`](./tests/) and use **[GUT](https://github.com/bitwes/Gut) 9.4.0** (Godot 4.3).

### Run locally (headless)

```bash
# From the repo root, with Godot 4.3+ on PATH as `godot`:
godot --headless --import --quit || true
godot --headless -s addons/gut/gut_cmdln.gd \
  -gdir=res://tests -ginclude_subdirs -gexit -glog=1
```

Or open the project in the editor and use the **GUT** bottom panel → **Run All**.

| Suite | Path | Covers |
| --- | --- | --- |
| Unit | `tests/unit/` | Iso helpers, GameState hunger/health/day/flags, walkability |
| Product intent | `tests/product/` | Happy path, party switch, hazard/detour, exit gate, hunger/food, splash dismiss |

CI: [`.github/workflows/tests.yml`](./.github/workflows/tests.yml) installs Godot 4.3 on Ubuntu and runs the same command (skips cleanly if the Godot download/setup step fails).

### Controls

| Input | Action |
| --- | --- |
| WASD / Arrow keys | Move selected character |
| Tab | Cycle party leader |
| 1 / 2 / 3 / 4 | Select Mira / Calder / Wren / Joss |
| Walk into food | Pick up ration |

### Suggested path (under ~5 minutes)

Crash site → grab food on the path → cross the wooden bridge → **detour around the rock choke** (or tank the beast) → blue exit marker north.

## Play in the browser

Free static demo (no accounts, no API tokens):

**https://the-land-unclocked.pages.dev/play/**

Re-export after gameplay changes (Godot 4.3+ with web export templates):

```bash
godot --headless --import --quit || true
godot --headless --export-release "Web" "site/play/index.html"
```

## Marketing site

Static Cloudflare Pages landing page: [`site/`](./site/) (marketing at `/`, playable build at `/play/`).

Connect Pages project **`the-land-unclocked`** to this repo with:
- **Build command:** _(none)_
- **Output directory:** `site`

See [`docs/cloudflare-deploy.md`](./docs/cloudflare-deploy.md).

## Project layout

```
project.godot
scenes/          main, world, party member, food, hazard, hud, splash
scripts/         gameplay (GDScript)
tests/           GUT unit + product-intent tests
addons/gut/      GUT 9.4.0 test runner
assets/sprites/  placeholder PNGs
assets/brand/    locked plateau emblem (title/splash + window icon)
site/            Cloudflare Pages root (marketing + play/)
site/play/       Godot 4 single-threaded HTML5 export
docs/            deploy notes
```

## Run limitations

- Placeholder art only; no audio yet.
- Survival is minimal (slow hunger drain + food heal + hazard damage) — fuller systems come later.
- Validated with Godot 4.3 headless import/boot; play in the editor for the full slice.

## License note

Inspired remake for personal / exploration purposes. Do not ship third-party commercial assets with this project.
