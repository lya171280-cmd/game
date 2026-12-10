# SkyDash Runner 🏃‍♂️☁️

An **endless runner** game for Android built with **Godot 4.8** and **Kenney CC0 assets** (professional packs, not AI-generated art).

## Gameplay
- Auto-running hero — tap / Space / W / ↑ to **jump**, tap again for **double jump**
- Dodge crates, spikes and flying birds
- Collect coins — speed keeps increasing
- Best score saved locally + global **Supabase leaderboard**

## Tech
| Item | Value |
|---|---|
| Engine | Godot 4.8-stable (GL Compatibility renderer) |
| Assets | Kenney.nl CC0 packs (platformer characters, redux, backgrounds, UI, audio) |
| Backend | Supabase (leaderboard table via REST) |
| Target | Android APK (arm64-v8a) |
| Resolution | 1280×720 landscape |

## Build (CLI)
```bash
godot --headless --path . --import
godot --headless --path . --export-release "Android" build/skydash.apk
```

## Project structure
```
skydash/
├── project.godot
├── scenes/Main.tscn
├── scripts/            # main, player, hud, leaderboard
├── assets/             # Kenney art + audio (CC0)
├── config/supabase.json
└── export_presets.cfg
```

## License
Game code: MIT. Art/audio: Kenney.nl (CC0).
