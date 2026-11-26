# Starforge Mobile — Project Plan

**Codename:** Starforge Mobile
**Owner:** Luminary (CEO) / Nagi (Project Lead) / Mico (COO, advisor)
**Target launch:** v1.0 in ~10 weeks from 2026-08-29
**Re-baselined:** 2026-10-25 — original 9/12 -> 11/07 chain was blown (see "Schedule Re-baseline" below)

---

## Milestones

### v0.1 — "Playable Loop" (target **2026-11-15**, re-baselined from 2026-09-12)

**Scope decision (2026-10-29):** v0.1 ships **1 lane, 1 tower per side** (player + enemy).
3 lanes + side towers + king tower move to **v0.3**. This is a deliberate MVP cut — the
win/lose loop needed exactly two towers on one lane to be reachable at all.

- ✅ Godot 4 project scaffold + GitHub repo
- ✅ 1 arena, 2 towers (player + enemy), 1 lane — `Tower.gd`: 1200 HP each, `take_damage()`, 2-state art (intact/damaged), hit flash + shake, and the `towers` group so units can acquire them via `Unit._acquire_tower_target()`. **3 lanes + 2 side towers + king tower → v0.3**
- ✅ 4 units (Marine / Marauder / Hellion / Siege Tank) walk + attack + die — all 4 have script + scene + full 13-frame idle/walk/attack/death sets
- ✅ Card hand (4 cards) + tap-to-deploy — `CardBar` + `UnitCard`: tap card → tap lane, deploys at the tapped x. ⚠️ **Deviation from GDD §5**: the GDD says "tap card → drag to lane → release"; v0.1 ships tap-to-tap and drag is **not** implemented. Keyboard `1`–`4` still spawn at the fixed point.
- ✅ Minerals HUD + regen (5 start / 10 max / 1 per 2.0s) — verified by `tests/smoke_test.tscn`
- ✅ Basic AI opponent (scripted deployment) — `AiOpponent`: first unit at 18s, then one every 9s, rotation hellion → marine → marauder → hellion, team 1, walks left toward the player tower, spends no minerals
- ✅ Win/Lose screen — `ResultOverlay`: VICTORY / DEFEAT + RESTART. Enemy tower falls → VICTORY, player tower falls → DEFEAT; the match pauses and the overlay stays interactive
- ✅ Sound — `Sfx` autoload (`SfxBank.gd`) + 5 events (deploy / hit / death / mineral / win), engine-side gain, 8-voice pool
- ✅ Art — 74 runtime assets delivered (69 PNG + 5 WAV), 0 cost (procedurally synthesised locally, no paid API). King-tower art exists but no `KingTower` node yet → v0.3
- ✅ APK rebuilt + installed + launched on Android emulator — 2026-10-29 08:28, 28.2 MB (`build/starforge.apk`, sha256 `d3a2214…`), contains AI opponent + result screen + SFX
- ✅ **Tap-to-deploy verified on device** — card select → lane deploy → unit on the lane, minerals 10 → 7 (Marine = 3). Found and fixed a real bug doing this, see below.
- ✅ **Both outcomes seen on a real device** — DEFEAT (the AI pushed and killed the player tower) and VICTORY (siege tank + marines took the enemy tower, green "Enemy tower destroyed" + RESTART). Both on `Medium_Phone_API_36.1`, same APK as shipped. Headless gates alone never proved this.
- ✅ Full loop reachable both ways — measured headless: idle player loses in 32.6s, active player wins in 28.6s
- ✅ **Match length ~30s — a fast-paced duel (measured, not estimated)** — Tower HP and AI cadence are tuned for a quick loop: a v0.1 match runs **~30 seconds**, and both outcomes are reachable on a phone. **Wording decision (Luminary, 2026-10-30 — Option B):** v0.1 is stated as **a ~30-second match / fast-paced duel**, and the **3-minute pacing target moves to v0.3 Pacing Pass**. **No v0.1 numbers change** — lane speed, AI first unit at 18s / one every 9s, and 1200 tower HP all stay exactly as they are. A retune would need a re-balance + a full gate re-run + another device pass, which is not worth it for a wording change.
- **Deliverable:** finish a match vs the AI on your phone — **met** (v0.1 wording: **~30-second match / fast-paced duel**; the 3-minute pacing target moved to v0.3 on 2026-10-30)

**Status 2026-10-30:** **10/10 done** — the wording item is closed (Luminary's Option B: restate v0.1 as ~30s / fast-paced duel, 3-minute pacing target to v0.3, no number changes). Every gate green:
SFX wiring 25, match result 24, UI 118, tower feedback 40, tap input 8, smoke test 14/14.

**Status 2026-10-31:** v0.1 unchanged (10/10) — the night's work went into **v0.3 prep**: the pacing recorder landed, so the Pacing Pass has data to retune against. Full suite re-run green: SFX wiring 25, match result 24, UI 118, tower feedback 40, tap input 8, **pacing stats 27**, smoke test 14/14. **Verified on the device too**: the APK was rebuilt and installed on `Medium_Phone_API_36.1`, a tap session wrote a record on the phone (6 card taps, 5 lane taps, 4 marine deploys, 135.7s, DEFEAT) and it was pulled off the device with `adb shell run-as com.starforge.game cat files/stats/matches.jsonl` — the file path, the counters and the aggregate all work where the player touches.

**Bug found and fixed 2026-10-29 (tap-to-deploy was dead on a real device):**
On Android one physical tap reaches Godot **twice** — the real `InputEventScreenTouch`
**and** the mouse event Godot emulates from it (`emulate_mouse_from_touch` is on by
default). The card handler treated both as presses, so one tap selected the card and
immediately deselected it: the card hand did **nothing** on a real phone. Every headless
gate was green, because the harness pushes one synthetic event and never sees the pair.
Fix: `src/core/TapInput.gd` — one place that decides what counts as a real press, used by
both `UnitCard` and `Arena`. New gate `tools/accept_tap_input.gd` (8 checks) replays the
real Android event pair and asserts one tap does exactly one thing.

### v0.3 — "Pacing Pass" (target **2026-12-06**, re-baselined from 2026-09-26)
- ✅ **Pacing telemetry — every match recorded to disk** (landed 2026-10-31) — `src/core/MatchStats.gd` (autoload) writes one JSON record per match (duration, taps, deploys, card selects, minerals, win/loss, per-card deployed/lost/win rate) to `user://stats/matches.jsonl` plus an aggregate `summary.json`. The retune reads real numbers instead of estimates — the same discipline that caught the v0.1 "3-minute" wording. Gate `tools/accept_pacing_stats.gd` (27 checks) plays two matches and reads the file back. Spec: `docs/PACING_DATA.md`
- [ ] **Fix the frozen-unit bug — it decides who wins** (found 2026-10-31) — `src/units/Unit.gd:54` asks a cached target for its type before checking that it is still alive: `if _target is Tower and ...`. When the target was a unit that died (and was freed), that raises "Left operand of 'is' is a previously freed instance" **every frame** and aborts `_physics_process` — so the unit freezes for good (it never walks, never shoots). Measured with the fix applied: the idle player still loses in 32.5s, but the **defending player now loses too** (250.7s, was a 28.5s VICTORY). In other words v0.1's "the player can win" rests on this bug: the AI's units freeze when the player's marines die, so the AI's push stalls. Fixing it is a **balance change**, not a cleanup — it needs the v0.3 re-balance, the full gate re-run and another device pass. **Left unfixed on purpose on 2026-10-31.**
- [ ] **Fix the frozen-unit bug — implementation landed on `feature/v0.3-pacing` (2026-11-10), NOT on main** — the validity check now runs BEFORE the type check (`is_instance_valid(_target)` first, then `_target is Tower`), so a freed target no longer raises the per-frame error and no longer freezes the unit. Branch commit `f98f81d` (pushed to origin). **This is a balance change, and the re-balance has NOT been done yet — so the branch is not merge-ready.** Measured consequence of the fix, same numbers as before: the idle player still loses, and **the defender's win disappears at v0.1 numbers** — `tools/accept_pacing_stats.gd` (27 checks) goes **PASS on main → FAIL 4/27 with the fix** (both played matches are DEFEAT, win rate 0.000), because that gate's expected VICTORY rests on the bug. All other gates are green on the branch: SFX wiring 25, match result 24, UI 118, tower feedback 40, tap input 8, smoke 14/14. Next: pick the new balance in `docs/V03_PACING_SWEEP.md`, then re-run the full suite + a device pass before any merge.
- [ ] **Fix the frozen-unit bug — the re-balance IS done now (2026-11-26): the branch is technically merge-ready** — the balance it needed was picked by measurement, not by guess: both towers **4200 HP**, AI first unit **30.0 s**, AI interval **18.0 s** (`scenes/main/main.tscn`). With those numbers the full suite is green **including the gate the fix had broken** — `tools/accept_pacing_stats.gd` (27) is **PASS again** (it was FAIL 4/27 with the fix alone, at v0.1 numbers), because the re-balance puts the defender's win back on a real footing instead of on the freeze bug. Full suite on the exact commit tree: SFX wiring 25, match result 24, UI 118, tower feedback 40, tap input 8, **pacing stats 27**, smoke 14/14. **Device pass done** (AVD `Medium_Phone_API_36.1`, APK `build/starforge.apk` 28,292,938 bytes, sha256 `09d863f301998d0d525b42343a741bcf023e3b93adfe172a3338824a8edded51`): installs + launches, **tap-to-deploy confirmed on the phone** (card tap → lane tap → HUD Minerals 10 → 8, unit spawns at the player tower), two matches ran to a verdict on the device (DEFEAT 72.17 s / VICTORY 73.86 s with 10 deploys + 37 minerals + 29 taps) and were written to `user://stats/matches.jsonl`, `logcat` **0** `SCRIPT ERROR` / **0** `FATAL EXCEPTION`. **Still not merged to `main`, on purpose** — two things are the owner's call, not a technical step: (a) the match-length spread (below) is a **unit-balance** question, and (b) the direction/priority of the v0.3 line itself is undecided. `main` is untouched at 1200 HP / 18 s / 9 s and v0.1 (10/10, tag `v0.1.0-alpha.1`) is not reopened.
- [ ] 3 lanes + 2 side towers + king tower (pulled forward from v0.1)
- [ ] Match timer + sudden death
- [ ] Match length retune → **~3 min per match** (the pacing target moved here from v0.1 on 2026-10-30 — v0.1 ships ~30s fast duels; GDD §5 still states 5-8 min, reconcile the exact number at retune kickoff) — **sweep measured 2026-11-10, re-measured 2026-11-26 in five passes / 28 configs** (`tools/tune_pacing.gd`, full grid in `docs/V03_PACING_SWEEP.md`). ⚠️ **The 2026-11-10 conclusion was wrong and cost 16 days**: it said *"one duration number cannot serve both player types, so which scenario defines 'a match' is a design call for Luminary"*. That was an artifact of only ever sweeping **symmetric** tower HP. The idle match ends when the AI kills the **player's** tower and the engaged match ends when the player kills the **enemy's** tower — with two separate HP numbers they move in **opposite** directions, so the "pick a scenario" dilemma did not exist. **The re-balance is landed and device-verified** (both towers 4200 HP, AI 30.0 s / 18.0 s): idle DEFEAT 69.2 s, defender VICTORY 189.9 s, marine-only VICTORY 189.7 s — the careful player lands at **3.2 min**, the idle player is ejected in ~69 s (a fast fail, matching the mobile-friendly "~30 s fast duel" v0.1 already shipped). **The remaining problem is the spread, and it is NOT a tuning question**: with the aggressive "spammer" profile added to the harness (it was missing — the device pass caught a real player winning in 74 s that the harness's profiles could not see) the four profiles land at **35.7 s / 69.2 s / 189.7 s / 189.9 s**. Raising only the enemy tower to 8400 lifts the spammer to 207 s but pushes the careful player to a **420 s timeout**, so enemy HP trades the fast end of the spread for the slow end. The spread comes from **unit stats** (Siege Tank 30 px/s vs Hellion 130 px/s), so a uniform ~3 min for every strategy needs a **unit rebalance**, not more tower HP — owner's call, and the choice of which profile defines "a match" is the same call. **No v0.1 number has changed on `main`** (still 1200 HP / 18 s / 9 s).
- [ ] Tutorial (3 screens)
- [ ] Settings menu (audio, controls)
- [ ] Save/load (player prefs)
- [ ] Sound + music pass
- [ ] 1 internal playtest + fix critical bugs
- **Deliverable:** Smooth ~3-min match (pacing target moved here from v0.1 on 2026-10-30), tutorial explains the game in 30s

### v0.5 — "Engagement Test" (target **2026-12-20**, re-baselined from 2026-10-10)
- [ ] Expand to 8 cards (add Reaper, Medic, Stim, Medivac)
- [ ] Battle Pass (7-day, 2 tiers)
- [ ] Daily login + daily missions
- [ ] Card pack rewards
- [ ] Rewarded ads integration
- [ ] Internal beta (10 testers)
- **Deliverable:** Closed beta build on TestFlight-equivalent Android track

### v0.8 — "Soft Launch" (target **2027-01-17**, re-baselined from 2026-10-24)
- [ ] TapTap China soft launch
- [ ] Balance pass based on telemetry
- [ ] Bug bash + crash rate <1%
- [ ] 12-card roster
- [ ] Visual polish pass (VFX, juice)
- **Deliverable:** Live on TapTap with 1000 DAU

### v1.0 — "Launch" (target **2027-02-07**, re-baselined from 2026-11-07)
- [ ] Google Play worldwide launch
- [ ] F2P economy live
- [ ] Cosmetics shop (3 sets)
- [ ] First paid Battle Pass
- [ ] Discord community + bug report channel
- **Deliverable:** Public Android launch, marketing push

### v1.5 — "PvP & Social" (Post-launch, target 2027-03-21)
- [ ] 1v1 async PvP (climb ladder)
- [ ] Clan system
- [ ] Leaderboards
- [ ] 1 more arena (different terrain)

---

## Schedule Re-baseline (2026-10-25)

Original chain assumed a 10-week run from 2026-08-29. Actual: the `7356a27`
skeleton landed 2026-10-16 (**34 days** after the 9/12 v0.1 target), and every
downstream milestone date had already passed unaddressed. Re-baselining the
whole chain from today rather than only v0.1:

| Milestone | Original | Re-baselined | Slip |
|---|---|---|---|
| v0.1 Playable Loop | 2026-09-12 | **2026-11-15** | +64d |
| v0.3 Pacing Pass | 2026-09-26 | 2026-12-06 | +71d |
| v0.5 Engagement Test | 2026-10-10 | 2026-12-20 | +71d |
| v0.8 Soft Launch | 2026-10-24 | 2027-01-17 | +85d |
| v1.0 Google Play Launch | 2026-11-07 | 2027-02-07 | +92d |

**Checkpoint discipline** (the actual lesson from the 34-day miss — no milestone
was reported as missed until it was long gone):
- **2026-10-29** — towers with HP + target priority + Marauder/Siege Tank stats — ✅ landed 10-27 (`c5e1ccd`)
- **2026-11-05** — card hand + deploy + enemy spawner — ✅ landed 10-28 (`86ec446`, `037f012`)
- **2026-11-12** — win/lose screen + asset pass — ✅ landed 10-28 (`037f012`); playtest still open
- **2026-10-29** — device playthrough of the v0.1 loop — ✅ done, and it caught the tap-to-deploy bug
- **2026-11-05** — Luminary call on the match-length target (retune vs restate) — ✅ landed 2026-10-30: **Option B** (restate the wording; the 3-minute pacing target moves to v0.3, no v0.1 numbers change)

### Known risks to v0.1

| Risk | Impact | Mitigation |
|---|---|---|
| Headless gates pass while the device is broken (the tap bug lived here for 3 days) | Green gates gave false confidence; the real feature was dead on the only surface the user touches | Gates now replay the **real Android event pair** (`tools/accept_tap_input.gd`); every v0.1 change is also verified by installing the APK and driving the actual UI |
| Match length ~30s vs the 3-minute deliverable | The headline deliverable reads as unmet, or worse, gets reported as met | **Closed 2026-10-30** — Luminary picked Option B: v0.1 is worded as a ~30-second fast-paced duel, the 3-minute pacing target moves to v0.3 Pacing Pass, and no v0.1 numbers change. Measure, don't estimate (`tools/measure_match.gd`) keeps the wording honest |
| v0.1 ships 1 lane / 2 towers vs the GDD's 3 lanes + king tower | v0.1 does not exercise side-tower → king-tower activation or multi-lane targeting | Explicitly cut, tracked in v0.3 with its own checklist item |

## Roles

| Role | Who | Focus |
|---|---|---|
| CEO / Direction | Luminary | Big calls, monetization, marketing |
| Project Lead | **Nagi (me)** | Day-to-day, scope, scheduling, blockers |
| COO / Advisor | Mico | Daily patrol, cross-project alignment |
| (Future) Engineer | TBD | Once budget allows |
| (Future) Artist | TBD | Once budget allows |

For v0.1-v0.5: Nagi is sole executor using godogen pipeline + ComfyUI assets.

---

## Risks

| Risk | Mitigation |
|---|---|
| Godot 4.6 mobile performance (Android low-end) | Test on entry-level device weekly; GL Compatibility renderer; pixel-art = cheap |
| AI opponent too easy / too hard | Scripted phases (early = passive, mid = balanced, late = aggressive); tune by week 3 |
| Art pipeline bottleneck | ComfyUI batch generation upfront; 4 cards × 8 sprites (idle/walk/attack/death × 2 directions) = 64 sprites, doable in 1 day |
| Luminary shifts priority again | OK — park in `paused/` branch, resume when reprioritized |

---

## Definition of Done (per milestone)

- [ ] All milestone features shipped
- [x] APK builds cleanly (verified 2026-10-29: `build/starforge.apk` 28.2 MB, sha256 `d3a2214…`, installs + launches on Android emulator, AI opponent + result screen + SFX present)
- [x] Deploy flow verified **on device**, not only in headless gates (2026-10-29)
- [ ] No P0 bugs open
- [ ] Internal playtest (Nagi + Mico) passes
- [x] Luminary notified with build link + test path (2026-11-05: package delivered to owner in the Discord thread)

---

## Tooling

- **Godot 4.6** (`/opt/homebrew/bin/godot`)
- **JDK 17** (`/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home`)
- **Gradle 8.6** (in android/ template)
- **gh CLI** for repo operations
- **godogen pipeline** for code generation
- **Local Python + PIL** for sprite assets (`tools/*_sprite_generator.py`) and local `wave` synthesis for SFX — 0 cost, no API keys
- **Web render check** — `tools/check_web_render.sh` (plus `tools/web_render_check.js`):
  asserts the web build serves, substituted its `$GODOT_URL` placeholder, booted an engine
  with a real WebGL2 context, and drew the board. Run it before calling any web build
  delivered.

---

## Open Questions for Mico

1. Should Starforge be **public or private** repo on GitHub during dev?
   (Default: public, matching suika-game-android convention. Flag for Mico.)
2. **Cross-project resource sharing:** can Starlight Jump / Suika tooling (Java17 path, Gradle configs) be lifted into a shared `_tools/` repo?
3. **Telemetry:** which analytics SDK? (Firebase / Sentry / custom / none)
4. **PvP for v1.5:** do we self-host or use PlayFab/Photon?

---

## v0.1 playtest delivery — 2026-11-05 (HEAD `1dc4a90`)

**What was delivered**
- Android build from clean HEAD `1dc4a90` (release template, arm64 only):
  `build/starforge.apk` 26.47 MB, sha256 `00accb8ea8301d5c…`, signed with the project's
  debug keystore (CN=Godot, SHA-256 `22038ef4…`) → installs over the 10/31 build
  without uninstalling.
- Web build (Mico's export, `build/play/`) → http://127.0.0.1:8123/play/index.html
- Discord thread `#proj-game-starlight-jump › starforge-mobile`: package posted as
  **2 parts** (13.24 MB each) because Discord caps attachments near 25 MB and the
  engine `.so` is already at the deflate limit (level 9 saves 45 KB).

**Verified on device (emulator `Medium_Phone_API_36.1`)**
- `adb install` → Success; launch → Godot 4.6 / Vulkan 1.3 (llvmpipe), main loop up.
- Board renders: both towers, lanes, 4-card bar, mineral HUD.
- A full match runs to a verdict (idle player loses at ~32 s, matching the measured
  32.6 s idle-loss baseline).
- **Tap-to-deploy confirmed**: card tap changes the card bar, lane tap drops the
  mineral counter (8 → 7) and spawns a unit at the player tower.
- **RESTART confirmed working**: the button sits at viewport centre +250..334
  (`src/ui/ResultOverlay.gd`), i.e. game (360, 932); tapping it dismisses the
  overlay (scrim brightness 1245 → 8224) and the board returns.

**Gate status at HEAD** — 25 / 24 / 118 / 40 / 8 / 27 + smoke 14/14, all green.
- **Web build renders** (verified 2026-11-05, 20:0x): `tools/check_web_render.sh` drives
  headless Chrome over CDP with software ANGLE
  (`--enable-unsafe-swiftshader --use-angle=swiftshader`), confirms the engine boots with
  a WebGL2 context, and asserts the canvas actually drew — the colour histogram is an
  exact match to the native Android render: `(107,114,128)` 86%, `(170,179,194)` UI grey,
  `(42,63,102)` board blue, `(200,212,228)` text, with the HUD band at y0-64 (61 distinct
  colours) and the 4-card bar at y1088-1152 (54). The earlier "headless Chrome has no
  WebGL2" blocker was a missing flag, not a sandbox limit.

**Open follow-ups**
- v0.3 Pacing Pass (3-minute target) is still the pacing owner — unchanged.
- The frozen-unit bug (`src/units/Unit.gd` freed-instance check) stays unfixed by
  design; it is a balance change, tracked in v0.3.
