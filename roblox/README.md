# TFS_TILE — Roblox Rendition

A 3D transposition of [TFS_TILE](https://thefinalserver.com) built in Roblox Studio.

Same tile. Same mythology. Same anthem. Different dimension.

## Status
- Phase 1: Arena + movement + dash + HUD
- Phase 2: Enemies (patrol/chaser/bouncer/sniper/splitter/teleporter) + collision + death
- Phase 3: Keys + wave progression + combo + score + death screen with RUN AGAIN
- Phase 4: Aspect mythology (GENESIS → GROWTH → APEX → DECAY → VOID, arena color shifts per key)
- Phase 5: Boss waves every 10 (named, HP bar, dash-to-damage)
- Phase 6: Card draft between waves (12 cards, 4 rarities)
- Phase 7: 30 WAV audio assets wired (ambient pads, chimes, SFX, anthem)
- Phase 8: Dash-kill snipers/splitters, magnetism card pull, basic character select
- Phase 9 (in progress): Characters with unlocks + ascension difficulty tiers (porting from web `index.html`)

## Layout

```
roblox/
├── TFS_TILE.rbxl          # Roblox place file (binary; Studio reads/writes this)
├── default.project.json   # Rojo manifest — maps src/ to DataModel
├── src/                   # Authoritative source for all user scripts
│   ├── StarterPlayer/StarterPlayerScripts/
│   │   ├── EnemySystem.client.lua
│   │   ├── KeySystem.client.lua
│   │   ├── AspectSystem.client.lua
│   │   ├── AudioSystem.client.lua
│   │   └── PlayerController.client.lua
│   ├── StarterGui/
│   │   ├── CardDraft.client.lua
│   │   ├── CharSelect.client.lua
│   │   ├── DashHUD.client.lua
│   │   └── DeathScreen.client.lua
│   ├── ServerScriptService/   # Phase 9 server scripts land here
│   └── ReplicatedStorage/     # RemoteEvents land here
└── README.md
```

## How to edit

The `src/` tree is the canonical source. The `.rbxl` is the runnable build.

- **Editing in Studio (live)**: open `TFS_TILE.rbxl`, edit scripts, save. Then mirror the change to `src/<path>.client.lua` to keep git in sync.
- **Editing on disk**: edit `src/<path>.client.lua`, then paste/sync the change into Studio (manual today; Rojo round-trip is a follow-up).
- The Studio MCP can read/edit scripts in a running Studio instance — see `script_read` / `multi_edit` tools.

## Web Version
- Live: https://thefinalserver.com / https://play.thefinalserver.com
- Source: `../index.html` at the repo root (5567 lines, vanilla JS) — canonical spec for Phase 9 characters/ascension/cards
