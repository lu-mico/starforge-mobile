# v0.3 Pacing Sweep — the measured grid

**Measured:** 2026-11-10 (first grid) and 2026-11-26 (four more passes, 28 configs)
**Harness:** `tools/tune_pacing.gd`
**Why:** the v0.3 Pacing Pass retunes toward **~3 minutes per match**. The
frozen-unit fix changes who wins, so no v0.1 number can be reused as-is —
every candidate has to be measured, not estimated (same discipline that caught
the v0.1 "3-minute" wording).

**Status 2026-11-26: the re-balance is picked, the full gate suite is green
with it, and it is device-verified. It lives on `feature/v0.3-pacing`; `main`
is still untouched.**

---

## The finding that matters (2026-11-26)

The 2026-11-10 conclusion — *"one duration number cannot serve both player
types, so which scenario defines 'a match' is a design call for Luminary"* —
**was wrong.** It was an artifact of only ever sweeping **symmetric** tower
HP. The two scenarios are decoupled by a knob that was never tried:

> the idle match ends when the AI kills the **player's** tower; the engaged
> match ends when the player kills the **enemy's** tower. With one shared HP
> number both durations move together. With **two** HP numbers they move in
> **opposite** directions — a tankier player tower pushes the idle match out
> while a tankier enemy tower pushes the engaged match out.

The symmetric grid therefore manufactured a "pick a scenario" dilemma that did
not exist. The cost of that wrong conclusion was **16 days** of the branch
sitting at a *measurement* step and looking like it was waiting on an owner
decision.

**But the asymmetric lever is not the answer either** — and the device pass
showed why. See *The real problem* below.

---

## The harness

The harness runs the **real arena scene** headless with the tuning knobs
applied to the live scene (tower `max_hp`, AI `first_spawn_delay` /
`spawn_interval`), and prints the duration and result of each match:

| profile | what the player does | who it represents |
|---|---|---|
| `idle` | never deploys | the player who walked away |
| `defender` | spends every mineral, **best unit first** (siege tank → marauder → marine → hellion) | the careful player |
| `marine` | only ever buys Marines | the weakest realistic card |
| `spammer` | cheapest **fast** unit first (hellion → marine → marauder → siege tank) | the aggressive player — **added 2026-11-26** |

```bash
godot --headless --script tools/tune_pacing.gd
SF_SWEEP=asym godot --headless --script tools/tune_pacing.gd   # one tagged subset
```

The sweep runs at `Engine.time_scale = 10`, so the durations it prints are
**game seconds**, not wall-clock. The watchdog is a real-time budget
(`ignore_time_scale = true`, 1800 s) — a scaled watchdog expired after 90 real
seconds and cut the first run off after 2 of 4 configs (fixed 2026-11-10).

`SF_SWEEP` selects rows by tag (`base`, `slow`, `tank`, `asym`, `asym2`,
`ship`) because a full pass takes ~30 real minutes and re-measuring a known row
is wasted wall-clock.

---

## The grid (28 configs, 5 passes)

### Pass 1 — symmetric HP, 2026-11-10 + 2026-11-26

| tower_hp | ai_first | ai_interval | idle | defender | marine-only |
|---|---|---|---|---|---|
| 3600 | 30.0 | 18.0 | DEFEAT 64.5s | VICTORY 173.6s | VICTORY 169.7s |
| 4200 | 30.0 | 18.0 | DEFEAT 70.2s | VICTORY 190.0s | VICTORY 204.2s |
| 4200 | 36.0 | 18.0 | DEFEAT 76.1s | VICTORY 179.7s | VICTORY 216.0s |
| 4800 | 36.0 | 21.0 | DEFEAT 81.4s | VICTORY 225.7s | VICTORY 275.0s |
| 4200 | 42.0 | 24.0 | DEFEAT 84.2s | VICTORY 159.8s | VICTORY 181.2s |
| 4200 | 48.0 | 27.0 | DEFEAT 91.2s | VICTORY 149.6s | VICTORY 165.0s |
| 4800 | 42.0 | 24.0 | DEFEAT 88.5s | VICTORY 186.4s | VICTORY 237.7s |
| 4800 | 48.0 | 27.0 | DEFEAT 95.6s | VICTORY 179.4s | VICTORY 213.5s |
| 5400 | 48.0 | 27.0 | DEFEAT 99.8s | VICTORY 252.8s | VICTORY 252.4s |
| 5400 | 54.0 | 30.0 | DEFEAT 107.2s | VICTORY 229.1s | VICTORY 202.3s |

Slowing the AI pushes the idle match out (64.5 → 107.2s) but it also
**shortens** the engaged match (the player's units live longer and chew
through the enemy tower faster) and it costs the player up to 54 s of dead air
before the first enemy unit appears.

### Pass 2 — tanky towers, brisk AI

| tower_hp | ai_first | ai_interval | idle | defender | marine-only |
|---|---|---|---|---|---|
| 5400 | 30.0 | 18.0 | DEFEAT 78.7s | VICTORY 247.4s | VICTORY 264.3s |
| 6000 | 30.0 | 18.0 | DEFEAT 83.0s | VICTORY 283.4s | VICTORY 317.1s |
| 7200 | 30.0 | 18.0 | DEFEAT 91.5s | VICTORY 348.4s | VICTORY 343.0s |
| 6000 | 36.0 | 21.0 | DEFEAT 90.0s | VICTORY 308.4s | VICTORY 273.9s |
| 7200 | 36.0 | 21.0 | DEFEAT 98.7s | VICTORY 366.5s | VICTORY 362.5s |
| 8400 | 36.0 | 21.0 | DEFEAT 107.2s | **TIMEOUT 420.0s** | VICTORY 375.2s |

### Pass 3 + 4 — **asymmetric** HP (the decoupled lever)

| player_hp | enemy_hp | ai_first | ai_interval | idle | defender | marine-only |
|---|---|---|---|---|---|---|
| 8400 | 4200 | 30.0 | 18.0 | DEFEAT 99.4s | VICTORY 193.4s | VICTORY 238.7s |
| 9600 | 4200 | 30.0 | 18.0 | DEFEAT 108.7s | VICTORY 190.0s | VICTORY 203.8s |
| 12000 | 4200 | 30.0 | 18.0 | DEFEAT 125.7s | VICTORY 205.4s | VICTORY 203.8s |
| 9600 | 4800 | 30.0 | 18.0 | DEFEAT 108.7s | VICTORY 209.0s | VICTORY 240.7s |
| 12000 | 4800 | 36.0 | 21.0 | DEFEAT 132.7s | VICTORY 222.5s | VICTORY 201.9s |
| 14400 | 4200 | 30.0 | 18.0 | DEFEAT 143.2s | VICTORY 176.1s | VICTORY 210.0s |
| 16800 | 4200 | 30.0 | 18.0 | DEFEAT 159.4s | VICTORY 181.8s | VICTORY 238.7s |
| 16800 | 4800 | 30.0 | 18.0 | DEFEAT 160.1s | VICTORY 209.0s | VICTORY 245.7s |
| 19200 | 4800 | 30.0 | 18.0 | DEFEAT 177.2s | VICTORY 244.5s | VICTORY 215.9s |
| 19200 | 5400 | 30.0 | 18.0 | DEFEAT 177.2s | VICTORY 246.9s | VICTORY 256.7s |

Asymmetry works — the idle side reaches 177 s while the engaged side stays
under 250 s. **But it is not the answer**, for the reason in the next section.

### Pass 5 — the shipped config, now with FOUR profiles

| player_hp | enemy_hp | ai | idle | defender | marine-only | **spammer** |
|---|---|---|---|---|---|---|
| 4200 | 4200 | 30/18 | DEFEAT 69.2s | VICTORY 189.9s | VICTORY 189.7s | **VICTORY 35.7s** |
| 4200 | 8400 | 30/18 | DEFEAT 70.2s | **TIMEOUT 420.0s** | VICTORY 405.0s | VICTORY 207.4s |

---

## The real problem: the spread is strategy, not tuning

**The spread between player strategies is 5×, and tower HP / AI cadence
cannot narrow it.**

At the shipped config the four profiles land at **35.7s / 69.2s / 189.7s /
189.9s**. Raising only the enemy tower to 8400 lifts the spammer to 207 s
(≈3.5 min) but pushes the careful player to a **420 s timeout** — the match
never ends. Enemy HP is not a free knob; it trades the fast end of the spread
for the slow end.

The spread comes from **unit stats**, not from the tuning knobs:

| unit | HP | damage | move speed | range |
|---|---|---|---|---|
| Marine | 200 | 25 | 90 px/s | 60 px |
| Marauder | 500 | 35 | 55 px/s | 50 px |
| Hellion | 350 | 30 | **130 px/s** | 40 px |
| Siege Tank | 900 | 80 | **30 px/s** | 350 px |

A siege-tank-first player walks a long, slow walk to the enemy tower
(30 px/s); a hellion spammer sprints at 130 px/s. The match length is
therefore **a function of what the player buys**, and the tuning knobs scale
every profile together.

### The device pass proved the harness was blind

On the phone (2026-11-26 21:20, final APK) an engaged player won in
**73.9 s** — 10 deploys, 37 minerals, 29 taps — while the harness's
`defender` profile reported 190 s for the same balance. The harness had **no
profile for the fastest way to win**, so it could not see the fast end of the
spread at all. The `spammer` profile was added because of that miss, and it
immediately showed 35.7 s.

**Cross-validation:** the harness's idle figure (69.2 s) and the device's
measured idle match (72.17 s, one marine deployed then abandoned) agree within
**4%** — so the headless numbers do predict the phone. The device is the
authority on *which profiles exist*, not on the durations.

---

## The shipped balance (on `feature/v0.3-pacing`)

| knob | v0.1 (main, unchanged) | v0.3 (this branch) |
|---|---|---|
| tower HP (both) | 1200 | **4200** |
| AI first unit | 18.0 s | **30.0 s** |
| AI interval | 9.0 s | **18.0 s** |
| frozen-unit bug | present (the defender's win rested on it) | **fixed** (`src/units/Unit.gd`) |

Measured with it (headless, game seconds):

| profile | result | duration |
|---|---|---|
| idle | DEFEAT | 69.2 s |
| defender | VICTORY | 189.9 s |
| marine-only | VICTORY | 189.7 s |
| spammer | VICTORY | 35.7 s |

Why this one:
- the **careful player lands at 3.2 min** — the ~3 min target;
- the **idle player is ejected in 69 s** — a fast fail, which is the
  mobile-friendly behaviour v0.1 already shipped ("~30 s fast duel");
- it **restores `accept_pacing_stats` to green** — the re-balance puts the
  defender's win back on a real footing instead of on the freeze bug.

### Gate consequence (measured, same tree)

| gate | main (v0.1) | `feature/v0.3-pacing` |
|---|---|---|
| `tools/accept_pacing_stats.gd` (27) | PASS | **PASS** (was FAIL 4/27 with the fix alone, at v0.1 numbers) |
| `tools/accept_sfx_wiring.gd` (25) | PASS | PASS |
| `tools/accept_match_result.gd` (24) | PASS | PASS |
| `tools/accept_ui.gd` (118) | PASS | PASS |
| `tools/accept_tower_feedback.gd` (40) | PASS | PASS |
| `tools/accept_tap_input.gd` (8) | PASS | PASS |
| `tests/smoke_test.tscn` (14/14) | PASS | PASS |

### Device pass (AVD `Medium_Phone_API_36.1`, final APK)

- APK `build/starforge.apk`, 28,292,938 bytes, sha256 `09d863f301998d0d525b42343a741bcf023e3b93adfe172a3338824a8edded51`
- installs, launches, `mCurrentFocus = com.starforge.game` — board renders
- **tap-to-deploy confirmed**: card tap → lane tap → HUD **Minerals 10 → 8**,
  unit spawns at the player tower
- a full match ran to a verdict on the phone: **DEFEAT 72.17 s** (one marine
  deployed then abandoned) and **VICTORY 73.86 s** (10 deploys, 37 minerals,
  29 taps), both written to `user://stats/matches.jsonl` on the device
- `logcat`: **0** `SCRIPT ERROR`, **0** `FATAL EXCEPTION`

---

## What is still open (not a tuning question)

1. **A uniform ~3 min for every strategy needs a unit rebalance, not more
   tower HP.** The 35.7 s vs 189.9 s spread comes from the siege tank's
   30 px/s vs the hellion's 130 px/s. Raising enemy HP to 8400 fixes the
   spammer's 35.7 s and breaks the careful player's match into a 420 s
   timeout. Closing the spread = rebalancing unit speed/damage/range (a
   design change), or accepting a spread and stating which profile defines
   "a match".
2. **Merge to `main` is the owner's call**, not a technical step: the v0.3
   line still has 3 lanes, tutorial, settings and save/load open, and the
   direction/priority of the whole line is undecided.
3. **v0.1 stays untouched.** `main` is still at 1200 HP / 18 s / 9 s; the
   v0.1 delivery (tag `v0.1.0-alpha.1`, 10/10) is not reopened by this work.

## Next

1. Owner picks: rebalance the units to compress the spread, or accept the
   spread and name the profile that defines "a match".
2. Re-run the grid + full gate suite + device pass on the chosen numbers.
3. Merge `feature/v0.3-pacing` into `main` only after that, and only with the
   v0.3 line's other scope in view.
