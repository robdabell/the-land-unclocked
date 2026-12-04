# The Land Unclocked

Feel-faithful **inspired remake** of a classic isometric lost-world expedition fantasy — new names, art, and plateau layout. **Stage 2** in **Godot 4.3+** (GDScript): expanded map, party AI, needs loop, inventory.

Repo: [`robdabell/the-land-unclocked`](https://github.com/robdabell/the-land-unclocked)

Original commercial assets and exact maps are **not** used or copied.

## What Stage 2 includes

1. **Plateau ≥2× Stage 1** — crash → bridge → **swamp / ridge fork** → flats → mountain pass (route choice, multi-biome)
2. **Party AI** — Mira / Calder / Wren / Joss with asymmetric temperament: follow-with-lag, speech (Calder first), sit when exhausted, abandonment when patience fails, Wren↔Joss couple hooks, leader transfer on death
3. **Needs loop** — hunger, thirst, energy, patience; rest vs progress; day/night clock + calendar pressure; food restores hunger only, canteen restores thirst only
4. **Inventory** — 4 slots each (+ bag expansion); pick / drop / use while the world keeps running; companion packs only in hailing distance
5. Ridge beast hazard, water refill (`R` at swamp pool), minimal HUD with full need bars

## Open & run (Godot 4)

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build is fine).
2. In Godot: **Import** → select this folder’s `project.godot` → **Import & Edit**.
3. Press **F5** (Run Project). Main scene is `scenes/main.tscn`.

## Tests (GUT, headless)

```bash
godot --headless --import --quit || true
godot --headless -s addons/gut/gut_cmdln.gd \
  -gdir=res://tests -ginclude_subdirs -gexit -glog=1
```

| Suite | Path | Covers |
| --- | --- | --- |
| Unit | `tests/unit/` | Iso, GameState needs/inventory/AI flags, walkability + map ≥2× |
| Product intent | `tests/product/` | Happy path, needs/AI, inventory, hazard routes, party switch, splash |

## Controls

| Input | Action |
| --- | --- |
| WASD / Arrows | Move selected character |
| Tab / 1–4 | Cycle / select leader |
| E / Space | Open/close pack (world keeps running) |
| P / Q / F | Pick / drop / use (while pack open) |
| C | Cycle hailed companion pack |
| ] | Next inventory slot |
| R | Refill canteen at water’s edge |

## Suggested path

Crash sand → grab bag/food on the approach → cross the bridge → **choose swamp (west, water) or ridge (east, beast)** → meet at the flats → push north to the blue mountain-pass marker.

## Play in the browser

**https://the-land-unclocked.pages.dev/play/**

Re-export after gameplay changes:

```bash
godot --headless --import --quit || true
godot --headless --export-release "Web" "site/play/index.html"
```

## Marketing site

Static Cloudflare Pages: [`site/`](./site/) — marketing at `/`, playable build at `/play/`. See [`docs/cloudflare-deploy.md`](./docs/cloudflare-deploy.md).

## Remaining gaps (Must #4–5 / later)

- Richer hazard set (snatch, sink-marsh pressure, tribes, bridge rescue set-piece)
- Full fail taxonomy + survivor-weighted epilogue polish
- Object puzzles (rope rescue, trade gifts) beyond v1 inventory
- Audio / mono film presentation pass

## License note

Inspired remake for personal / exploration purposes. Do not ship third-party commercial assets with this project.
