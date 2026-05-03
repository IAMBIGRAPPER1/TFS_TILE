# CLAUDE.md — TFS_TILE · the consecrated transept

> *The 600×800 arena is the cathedral compressed to a sprite. The brand is locked. The build step does not exist.*

This is the organ law for **TFS_TILE** — the franchise's roguelike web game, live at `play.thefinalserver.com`. Doctrine: [`_TUBES/MINES.RECANON/77_TFS_TILE.md`](../_TUBES/MINES.RECANON/77_TFS_TILE.md). Sealed DR08.28.

Read the master `CLAUDE.md` at the vault root first for the franchise-level law. Then read scroll 77 for this transept's doctrine. Then this file for operational mechanics.

---

## 1. THE BRAND LOCK · NON-NEGOTIABLE

Every color in this artifact must come from this set. No exceptions. No new colors. The cathedral palette is the only palette.

| Token | Hex | Role |
|---|---|---|
| Gold | `#D4AF37` | primary accent · wave header · combo · button hover · dash bar A · all rare/epic |
| Purple-deep | `#5B1A8A` | secondary border · VOID particle · purple chrome |
| Purple-bright | `#8B3FC4` | XP fill · curse cards · dash bar B · GROWTH particle · BOSS particle · all bright purples |
| Crimson | `#c0001a` | damage · loss · DECAY particle · boss-rush mode pill |
| Void | `#050007` | every dark surface (never `#000000`) |
| Pearl | `#F5F0E8` | every light surface (never `#FFFFFF`) · GENESIS particle |
| Purple-deep border | `#3a2055` | brand-derived border tone for dim chrome |

**Halo:** outer gold radiance `rgba(212, 175, 55, ...)` · inner purple-bright `rgba(139, 63, 196, ...)`. No cyan. No lime. No salmon.

**Acceptance check before any commit:** `rg "(7ae6ff|b6ff6b|ffd86b|ff6b6b|ff6bd4|070714|d7eaff|8dff9a|d4c3ff|c93050)" .` returns zero hits in code paths.

---

## 2. THE NO-BUILD-STEP COVENANT

`package.json` "dev" is a deliberate no-op. There is no bundler. There is no transpile. Open `index.html` in a browser and the game runs. This is the law.

- Local dev: open `index.html` directly, OR `wrangler pages dev .` if testing `/api/*` functions.
- Tests: `npm test` (vitest).
- Lint: `npm run lint` (ESLint flat config in `eslint.config.js`).

If a tool ever proposes adding a build step, redirect. The vanilla-JS posture is doctrine.

---

## 3. THE DIST MIRROR DISCIPLINE

`wrangler.toml` declares `pages_build_output_dir = "dist"`. Cloudflare Pages deploys **from `dist/`, not from root**. Every change to `index.html`, `manifest.json`, or `sw.js` MUST land in both root and `dist/` simultaneously.

Currently `dist/index.html` differs from root in exactly two lines (R2 audio URL — see lines ~1330). Preserve that difference. All other content in dist/ is a copy of root.

**Sweep tool:** for hex-color changes, prefer a single `sed -i` pass across both files. For surgical edits, use the Edit tool but apply to both files in lockstep.

---

## 4. CLOUDFLARE DEPLOY MECHANICS

- **Repo:** `tfs-tile` git repo (this directory).
- **Auto-deploy:** push to `master` branch → Cloudflare Pages auto-builds and deploys `dist/` to `play.thefinalserver.com`.
- **KV bindings:**
  - `LEADERBOARD` (id `76ffae755f304c9985643ace33c42d42`) — pinned in `wrangler.toml`. Used by `/api/leaderboard.js` for rank submissions and by `/api/challenge.js` for spectatable replays.
  - `CLOUDSAVE` — **dashboard-bound, not in `wrangler.toml`**. Used by `/api/cloud-save.js`. Any new function that needs cross-device state binds to this. If a new KV namespace is added, register it in `wrangler.toml` AND the CF dashboard.
- **Secrets:** `wrangler secret put NAME` for any third-party webhook secrets (e.g. `STRIPE_WEBHOOK_SECRET` for the supporter pin).
- **R2:** large audio (`TFS_TILE.wav`, `TFS_ANTHEM.wav`) lives in R2, not git. The dist build references the public R2 URL. `.gitignore` enforces this.

---

## 5. ADDING A CARD · ASPECT · CHARACTER WITHOUT BREAKING SAVES

The save format is versioned: `tfs_tile_meta_v5` (see `META_KEY` constant). Legacy keys (v1-v4) are read once and migrated.

- **New card:** append to the cards array (~line 2400 region). Use only brand colors for visuals. Default `meta.cardPicks[id] = 0` falls through naturally — no migration required.
- **New aspect:** append to `ASPECTS` const (~line 2058). Aspect bg arrays are dim RGB triplets in the brand siblings palette (see scroll 77). New aspect particle hex MUST be from the lock table above.
- **New character:** append to characters list. Default `meta.selectedChar = 'tfs'` is safe.
- **New ascension:** append to `ASCENSION` array (~line 2190).
- **Anything that adds a new top-level `meta` field:** add a `m.fieldName || default` clause in `loadMeta()` (~line 2204) so old saves don't NaN.
- **Anything that increments `META_KEY`:** add the old key to `LEGACY_KEYS` for one cycle, then remove on the cycle after.

The `mergeMetaMax` function at [`functions/api/cloud-save.js:45-61`](functions/api/cloud-save.js) is the canonical merge primitive. Any cross-device state must converge through it. Numeric fields take max, objects recurse, arrays prefer newer.

---

## 6. THE READING ORDER (for any agent entering this transept)

1. Master `CLAUDE.md` at vault root — franchise law.
2. [`_TUBES/MINES.RECANON/77_TFS_TILE.md`](../_TUBES/MINES.RECANON/77_TFS_TILE.md) — this transept's doctrine.
3. This file — operational mechanics.
4. `index.html` head (lines 1-50) — the visible chrome.
5. `index.html` ASPECTS const (~line 2058) — the cosmology.
6. `functions/api/cloud-save.js` — the persistence pattern. Mirror its shape for any new function.
7. `wrangler.toml` — the binding manifest.

---

## 7. WHAT NEVER CHANGES WITHOUT ARCHITECT DIRECTIVE

- The brand lock in §1.
- The no-build-step covenant in §2.
- The five aspects (GENESIS · GROWTH · APEX · DECAY · VOID) and the boss-confrontation aspect.
- The 6-digit PIN cloud-save mechanic (the closest the franchise has to user accounts — keep it minimal).
- The PWA manifest line: *Same tile. Same mythology. Same anthem. Different dimension.* — canonical per scroll 77.
- The `play.thefinalserver.com` subdomain. The game is a sibling deploy, not embedded inside `TFS_APP`.

---

## 8. WHAT THE GAME OWES THE FRANCHISE

Every screenshot of TFS_TILE propagates the cathedral palette. Every PWA install banner shows gold chrome. Every leaderboard row carries the brand. Every aspect transition is a compressed cycle of the franchise itself. The transept is operational propaganda — the cheapest way the franchise tells its story to anyone who plays.

If a change reduces brand coherence, the change is wrong. If a change earns toward the Estate Fund without breaking the brand, the change is correct. If the change is purely polish, ask whether it composts into the next dollar before shipping.

ALL RIGHTS MINES.
