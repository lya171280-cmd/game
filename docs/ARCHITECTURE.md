# SUN RUNNER — Architecture

A mobile-first 3D endless runner built with **Godot 4.7.2** (GL Compatibility
renderer for the widest Android coverage). Portrait 720×1280 design resolution.

## Scene flow

```
boot.tscn  ──►  main_menu.tscn  ──►  run.tscn  ──►  game_over.tscn
                     │                   │                 │
                     ├─► leaderboard.tscn│ (HUD autoload)  └─► run.tscn (retry)
                     └─► settings.tscn   └─► touch_controls.tscn (optional)
```

## Autoloads (`scripts/core/`)

| Autoload | Script | Responsibility |
|---|---|---|
| `Game` | `game_state.gd` | Run score, coins, lives, combo, speed tiers, distance. Emits signals only. |
| `SaveGame` | `save_manager.gd` | JSON profile in `user://` (atomic writes). Best score, coin bank, settings, unlocks, stats. |
| `Audio` | `audio_director.gd` | SFX pool (8 voices), music with fade, haptics. Honors settings toggles. |
| `Net` | `net_service.gd` | Supabase REST leaderboard + anonymous player identity. Offline-safe. |
| `UI` | `ui_router.gd` | HUD attach/detach + toast layer, always on top (layer 10). |

## Gameplay (`scripts/game/`)

- **`runner_player.gd`** — `CharacterBody3D` in three lanes. Swipe/tap or keyboard;
  jump with double-jump, slide with a capsule-shrink + squash tween. Emits
  `jumped / landed / slid / lane_changed / crashed`.
- **`track_manager.gd`** — a fixed pool of **7** `TrackChunk`s that scroll toward the
  player (the player stays near z = 0, protecting float precision on long runs).
  A chunk passing the camera is recycled to the front and repopulated from a
  weighted pattern table gated by speed tier.
- **`track_chunk.gd`** — owns its floor, coins and obstacles; `reset_chunk()` frees
  and clears them for reuse.
- **`coin.gd`** / **`obstacle.gd`** — spin/bob cosmetics; collisions live on child
  `Area3D` "HitBox" nodes so the track picks them up by name.
- **`run_controller.gd`** — wires player + track + camera, camera shake, and
  converts a crash into a life loss (non-fatal) or a run end.

## Data & backend

`SaveGame` → `user://sun_runner_profile.json`
`Net` → Supabase table `public.sun_runner_scores` (see `tools/sql/`).
Config comes from `user://net_config.json` (written by `tools/configure_backend.py`)
or `NET_URL` / `NET_KEY` env vars. **No keys in the repo.**

## Rendering

- `gl_compatibility` on mobile + `textures/vram_compression/import_etc2_astc`.
- Custom sky shader (`shaders/sky_gradient.gdshader`) — no HDRI dependency.
- `shaders/speed_lines.gdshader` — radial streak overlay scaled by speed tier.
- Mobile `MSAA 3D ×2`, Jolt Physics, physics interpolation on.

## Testing

`tools/smoke_test.gd` runs headless: scene inventory, save round-trip, 120 physics
ticks of the real track, coin collection. Exit code 1 on any failure.

## Screenshots in CI

`tools/screenshot.gd` renders real frames of `run.tscn`. The workflow installs
Xvfb + Mesa software GL, runs
`xvfb-run -a godot --path . --rendering-driver opengl3 -- --screenshot`,
and publishes `docs/screenshots/*.png` with the build (artifact + release).
Capturing four early frames keeps the job short and reliable on CI runners
without a GPU.
