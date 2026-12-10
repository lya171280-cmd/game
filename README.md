# ☀️ SUN RUNNER

A **mobile-first 3D endless runner** made with **Godot 4.7.2**. Three lanes, one
sunset, a speed curve that keeps climbing — swipe to weave, tap to jump, slide
under the gates. Coin bank, best score, haptics and an online leaderboard.

Built as an **Android APK** project (arm64-v8a, GL Compatibility renderer,
portrait 720×1280).

---

## Play / controls

| Action | Touch | Keyboard |
|---|---|---|
| Change lane | swipe ← / → or tap screen edges | `A` `D` / ← → |
| Jump (×2) | swipe ↑ or tap centre | `Space` `W` / ↑ |
| Slide | swipe ↓ | `S` / ↓ |
| Pause | HUD button | `Esc` |

On-screen buttons are available from **Settings → Control scheme**.

## Project layout

```
assets/         CC0 models + SFX + font (see docs/ASSETS.md)
scenes/         boot, menu, run, player, track chunks, hazards, HUD, UI screens
scripts/core/   GameState, SaveManager, AudioDirector, Net, UIRouter  (autoloads)
scripts/game/   runner player, track manager, coins, obstacles, run controller
scripts/ui/     menu / hud / pause / game over / leaderboard / settings
shaders/        stylised sunset sky, radial speed lines
tools/          headless smoke test, backend configurator, Supabase SQL
docs/           architecture + asset ledger
export_presets.cfg   "Android ARM64" preset
.github/workflows/   CI that builds a signed debug APK
```

## Run it locally

```bash
godot --path . --import          # first import
godot --path .                   # play in the editor / game window
godot --headless --path . --script tools/smoke_test.gd   # headless test suite
```

## Build the APK

**In CI (no local toolchain needed):** push to this branch — the
`Build Android APK` workflow installs Godot 4.7.2 + export templates + Android
SDK/NDK on a GitHub runner, exports `export/sun_runner.apk`, verifies it and
uploads it as the `sun-runner-apk` artifact. Pushing a `v*` tag also attaches
the APK to a GitHub Release.

**Locally:** install Godot 4.7.2 export templates, JDK 17 and Android SDK
(platform 35, build-tools 35, NDK), then:

```bash
godot --headless --path . --export-debug "Android ARM64" export/sun_runner.apk
```

## Backend (optional)

The leaderboard talks to Supabase through `scripts/core/net_service.gd`.
The table is created by `tools/sql/sun_runner_scores.sql`; then point the game
at your project **without putting keys in the repo**:

```bash
python3 tools/configure_backend.py --url https://<ref>.supabase.co --key <anon-key>
# or: export NET_URL=... NET_KEY=...
```

Without configuration the game runs fully offline and every network screen
degrades gracefully.

## Credits

Art, models, SFX and the *Lilita One* font are by **Kenney** (starter kit 3D
platformer; CC0 art / OFL font) — full ledger in `docs/ASSETS.md`. All gameplay
code, scenes, shaders and the icon are original to this project.
