extends SceneTree
## Starforge v0.3 pacing sweep — a tuning HARNESS, not a gate.
##
## Why it exists (2026-11-07, v0.3 Pacing Pass kickoff):
## The frozen-unit bug fix changes who wins, so every v0.1 number has to be
## re-measured before it can be tuned. This harness runs the real arena
## scene headless with the tower HP and the AI cadence overridden, and
## prints the two scenarios that matter:
##
##   idle     - the player never deploys (the AI has to be able to close a
##               match on its own)
##   defender - the player spends every mineral on the best unit it can
##               afford (the realistic best case)
##
## It prints the duration and the result for each, so the retune is driven
## by measurements and not by estimates — the same discipline that caught
## the v0.1 "3-minute" wording.
##
## Usage:
##   godot --headless --script tools/tune_pacing.gd
##
## Exit code 0 = the sweep ran (the verdict is the table, not the exit code).

const MAIN_SCENE := "res://scenes/main/main.tscn"
const TIME_SCALE := 10.0
const MAX_GAME_SECONDS := 420.0
const DEPLOY_X := 260.0

## The card order the defender buys in: the siege tank out-ranges the AI and
## does the most tower damage per mineral; the marine is the fallback.
const PREFERRED := ["siege_tank", "marauder", "marine", "hellion"]

## The order a SPAMMER buys in: the cheapest fast unit first. The hellion
## moves at 130 px/s (vs the marine's 90) and costs 4 (vs the marine's 3),
## so a player who spams hellions chews through the enemy tower far faster
## than the "best unit first" defender does.
##
## This profile was added 2026-11-26 after the DEVICE pass disagreed with
## the harness: an aggressive player beat the enemy tower in 74 s on the
## phone, while the harness's defender profile reported 190 s. The harness
## had no profile for the fastest way to win, so it could not see the fast
## end of the spread. Encode it and the spread is measurable.
const SPAMMER := ["hellion", "marine", "marauder", "siege_tank"]

## The sweep grid. Each entry is {tower_hp, ai_first, ai_interval}.
##
## Rows 1-4 are the original 11-10 grid (docs/V03_PACING_SWEEP.md) — kept so
## one table is comparable with the earlier run.
##
## Rows 5-10 (added 2026-11-26) extend the grid along the AI cadence only.
## Reason: the 11-10 grid showed the idle player crushed in 65-81 s while the
## engaged player won in 173-223 s, and the conclusion was "one duration
## cannot serve both player types". That is true for the knobs swept so far,
## but the AI cadence was only varied over 30-36 s of first unit / 18-21 s of
## interval. A slower AI should push the idle match out (fewer units on the
## field = slower tower kill) while leaving the defender's time-to-kill of the
## AI tower roughly unchanged (the defender's damage output does not depend
## on the AI's spawn rate). If that holds, there is a config where BOTH
## sides land near 3 minutes and the owner does not have to choose between
## the two scenarios at all. Measuring beats asking.
const CONFIGS: Array[Dictionary] = [
	{"tower_hp": 3600, "ai_first": 30.0, "ai_interval": 18.0, "tag": "base"},
	{"tower_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "base"},
	{"tower_hp": 4200, "ai_first": 36.0, "ai_interval": 18.0, "tag": "base"},
	{"tower_hp": 4800, "ai_first": 36.0, "ai_interval": 21.0, "tag": "base"},
	{"tower_hp": 4200, "ai_first": 42.0, "ai_interval": 24.0, "tag": "slow"},
	{"tower_hp": 4200, "ai_first": 48.0, "ai_interval": 27.0, "tag": "slow"},
	{"tower_hp": 4800, "ai_first": 42.0, "ai_interval": 24.0, "tag": "slow"},
	{"tower_hp": 4800, "ai_first": 48.0, "ai_interval": 27.0, "tag": "slow"},
	{"tower_hp": 5400, "ai_first": 48.0, "ai_interval": 27.0, "tag": "slow"},
	{"tower_hp": 5400, "ai_first": 54.0, "ai_interval": 30.0, "tag": "slow"},
	# Rows 11-16 (2026-11-26, second pass): the OPPOSITE lever from rows 5-10.
	# Slowing the AI pushed the idle match out (64.5s -> 107.2s) but it also
	# SHORTENED the engaged match (the player's units live longer and chew
	# through the enemy tower faster) and it costs the player 48s of dead air
	# before the first enemy unit appears. So: keep the AI brisk (first unit
	# at 30-36s) and make the TOWERS tanky instead. The question is where the
	# engaged match lands on ~180s that way.
	{"tower_hp": 5400, "ai_first": 30.0, "ai_interval": 18.0, "tag": "tank"},
	{"tower_hp": 6000, "ai_first": 30.0, "ai_interval": 18.0, "tag": "tank"},
	{"tower_hp": 7200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "tank"},
	{"tower_hp": 6000, "ai_first": 36.0, "ai_interval": 21.0, "tag": "tank"},
	{"tower_hp": 7200, "ai_first": 36.0, "ai_interval": 21.0, "tag": "tank"},
	{"tower_hp": 8400, "ai_first": 36.0, "ai_interval": 21.0, "tag": "tank"},
	# Rows 17-22 (2026-11-26, third pass): ASYMMETRIC tower HP.
	# The first two passes kept both towers at the same HP, and that is why
	# the two scenarios moved together:
	#   * the idle match ends when the AI kills the PLAYER's tower
	#   * the engaged match ends when the player kills the ENEMY's tower
	# With one shared HP number both durations rise and fall together, so
	# they cannot both sit near 180s. Two separate HP numbers move them in
	# OPPOSITE directions: a tankier player tower pushes the idle match out
	# while a tankier enemy tower pushes the engaged match out. These rows
	# sweep the player's HP and the enemy's HP separately.
	{"tower_hp": 0, "player_hp": 8400, "enemy_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym"},
	{"tower_hp": 0, "player_hp": 9600, "enemy_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym"},
	{"tower_hp": 0, "player_hp": 12000, "enemy_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym"},
	{"tower_hp": 0, "player_hp": 9600, "enemy_hp": 4800, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym"},
	{"tower_hp": 0, "player_hp": 12000, "enemy_hp": 4800, "ai_first": 36.0, "ai_interval": 21.0, "tag": "asym"},
	{"tower_hp": 0, "player_hp": 14400, "enemy_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym"},
	# Rows 23-26 (2026-11-26, fourth pass): the "both near 180s" hunt.
	# Rows 17-22 showed the decoupled levers:
	#   player_hp up  -> idle match LONGER  (the AI needs longer to kill it)
	#   enemy_hp  up  -> engaged match LONGER (the player needs longer to kill it)
	#   player_hp up  -> engaged match SHORTER (the AI's units die sooner against
	#                     a player that is busy defending a big tower)
	# So the two durations are separately controllable: raise the player's
	# tower until the idle match reaches ~180s, then raise the enemy's tower
	# until the engaged match reaches ~180s. These rows walk that path.
	{"tower_hp": 0, "player_hp": 16800, "enemy_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym2"},
	{"tower_hp": 0, "player_hp": 16800, "enemy_hp": 4800, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym2"},
	{"tower_hp": 0, "player_hp": 19200, "enemy_hp": 4800, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym2"},
	{"tower_hp": 0, "player_hp": 19200, "enemy_hp": 5400, "ai_first": 30.0, "ai_interval": 18.0, "tag": "asym2"},
	# Rows 27-28 (2026-11-26, fifth pass): the SHIPPED config plus one
	# enemy-HP-sensitivity row, measured with FOUR player profiles.
	#
	# The device pass (2026-11-26 21:20) disagreed with the harness: an
	# aggressive player beat the enemy tower in 74 s on the phone while the
	# harness's "defender" profile reported 190 s. The harness had no profile
	# for the fastest way to win, so it could not see the fast end of the
	# spread at all. The four profiles are now: idle / defender (best unit
	# first) / marine-only (weakest card) / spammer (cheapest FAST unit).
	#
	# Row "ship" is the shipped balance: both towers 4200, AI first unit 30 s
	# then one every 18 s. Row "ship_hi" raises only the ENEMY tower to see
	# whether a tougher enemy tower can pull the fast profile up to ~180 s
	# without pushing the slow profiles past a sane match length.
	{"tower_hp": 4200, "ai_first": 30.0, "ai_interval": 18.0, "tag": "ship"},
	{"tower_hp": 0, "player_hp": 4200, "enemy_hp": 8400, "ai_first": 30.0, "ai_interval": 18.0, "tag": "ship"},
]


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(720, 1280)
	Engine.time_scale = TIME_SCALE

	# Watchdog: a harness that throws mid-sweep leaves the SceneTree running
	# with nothing left to do, and the process then hangs instead of exiting.
	# The 11-07 run did exactly that (22 minutes of "Process still running").
	# This timer guarantees the harness always terminates.
	#
	# The budget is in REAL seconds: the timer must ignore Engine.time_scale
	# (the sweep runs the game at 10x). With the scale applied, a 900s budget
	# expired after 90 real seconds and cut the sweep off after 2 of 4
	# configs — the 11-10 run lost half the grid to this.
	var watchdog := Timer.new()
	watchdog.wait_time = 1800.0
	watchdog.one_shot = true
	watchdog.autostart = true
	watchdog.ignore_time_scale = true
	root.add_child(watchdog)
	watchdog.timeout.connect(func() -> void:
		print("=== sweep ABORTED: watchdog fired (1800 real s) ===")
		quit(2))

	print("=== Starforge v0.3 pacing sweep (tower HP x AI cadence) ===")
	print("p_hp   e_hp   ai_first  ai_interval | idle            | defender       | marine-only")
	for cfg in CONFIGS:
		var hp := int(cfg["tower_hp"])
		var p_hp := int(cfg.get("player_hp", 0))
		var e_hp := int(cfg.get("enemy_hp", 0))
		var first := float(cfg["ai_first"])
		var interval := float(cfg["ai_interval"])
		# SF_SWEEP selects which rows to run (comma-separated tags or "all").
		# The full grid lives in this file so any row can be re-measured; the
		# filter exists because a full pass takes ~30 real minutes and a
		# re-measure of a known row is wasted wall-clock.
		var want := OS.get_environment("SF_SWEEP")
		if want != "" and want != "all":
			var tags := want.split(",")
			var keep := false
			for t in tags:
				if t.strip_edges() == str(cfg.get("tag", "")):
					keep = true
			if not keep:
				continue
		print("--- config player_hp=%d enemy_hp=%d ai_first=%.1f ai_interval=%.1f ---" % [
			p_hp if p_hp > 0 else hp, e_hp if e_hp > 0 else hp, first, interval])
		var idle := await _run_match("idle", hp, first, interval, p_hp, e_hp)
		var defend := await _run_match("defender", hp, first, interval, p_hp, e_hp)
		var marine := await _run_match("marine", hp, first, interval, p_hp, e_hp)
		var spam := await _run_match("spammer", hp, first, interval, p_hp, e_hp)
		print("%5d  %5d  %s  %s | %s  %6.1fs | %s  %6.1fs | %s  %6.1fs | %s  %6.1fs" % [
			p_hp if p_hp > 0 else hp,
			e_hp if e_hp > 0 else hp,
			"%5.1f" % first,
			"%5.1f" % interval,
			idle["result"],
			float(idle["seconds"]),
			defend["result"],
			float(defend["seconds"]),
			marine["result"],
			float(marine["seconds"]),
			spam["result"],
			float(spam["seconds"])])

	print("\n=== sweep done ===")
	quit(0)


## Runs one full match with the tuning knobs applied. Returns
## {seconds, result}.
##
## `mode` says what the player does. It is a STRING, always:
##   "idle"    - the player never deploys (the idle player)
##   "defender"- the player spends every mineral, best unit first (the realistic
##             best case, and what tools/measure_match.gd drives)
##   "marine"  - the player only ever buys Marines (the line the pacing gate
##             drives, i.e. the weakest realistic card)
##
## The mode used to be a bool for idle/defender and the string "marine" for
## the third case, and GDScript compares a bool with a String by raising
## "Invalid operands 'bool' and 'String' in operator '=='" at runtime. The
## error aborted the function, the returned Dictionary was never built, and the
## harness hung instead of quitting (11-07 session, 22 minutes of nothing).
## One type for all three cases; no mixed-type comparison.
func _run_match(mode: String, tower_hp: int, ai_first: float, ai_interval: float,
		player_hp: int = 0, enemy_hp: int = 0) -> Dictionary:
	# The mineral economy is an AUTOLOAD and outlives the scene, so it has to
	# be reset or the second match starts broke.
	var minerals := root.get_node_or_null("MineralField")
	if minerals != null:
		minerals.call("reset")

	var packed := load(MAIN_SCENE) as PackedScene
	var arena := packed.instantiate()
	root.add_child(arena)
	await process_frame

	# Apply the tuning knobs to the LIVE scene (duck-typed on purpose: a
	# --script harness must not reference project classes).
	#
	# The player's tower and the enemy's tower can carry DIFFERENT HP. That is
	# the one knob that decouples the two scenarios:
	#   * the idle match ends when the AI kills the PLAYER's tower -> a
	#     tankier player tower pushes the idle match out;
	#   * the engaged match ends when the player kills the ENEMY's tower ->
	#     a tankier ENEMY tower pushes the engaged match out.
	# Symmetric HP therefore couples them (both durations move together),
	# while asymmetric HP moves them in OPPOSITE directions. Measured
	# 2026-11-26 - see docs/V03_PACING_SWEEP.md.
	for node in get_nodes_in_group("towers"):
		var is_player := int(node.get("team")) == 0
		var hp_for_tower := enemy_hp if is_player == false else player_hp
		if hp_for_tower <= 0:
			hp_for_tower = tower_hp
		node.set("max_hp", hp_for_tower)
		node.set("_hp", hp_for_tower)
	var ai := arena.get_node_or_null("AiOpponent")
	if ai != null:
		ai.set("first_spawn_delay", ai_first)
		ai.set("spawn_interval", ai_interval)
		ai.set("_timer", ai_first)

	var spawner := arena.get_node_or_null("UnitSpawner")
	if spawner == null:
		return {"seconds": -1.0, "result": "ERROR: no UnitSpawner"}

	var game_seconds := 0.0
	var result := "TIMEOUT"
	var last_purchase := -99.0

	while game_seconds < MAX_GAME_SECONDS:
		await process_frame
		game_seconds += root.get_process_delta_time()

		if paused:
			var overlay := arena.get_node_or_null("ResultOverlay")
			result = "VICTORY" if (overlay != null and overlay.call("is_victory")) else "DEFEAT"
			break

		if mode == "marine":
			if game_seconds - last_purchase > 1.0:
				if spawner.call("spawn_card", "marine", DEPLOY_X):
					last_purchase = game_seconds
		elif mode == "defender":
			if game_seconds - last_purchase > 1.0:
				for id in PREFERRED:
					if spawner.call("spawn_card", id, DEPLOY_X):
						last_purchase = game_seconds
						break
		elif mode == "spammer":
			if game_seconds - last_purchase > 1.0:
				for id in SPAMMER:
					if spawner.call("spawn_card", id, DEPLOY_X):
						last_purchase = game_seconds
						break

	paused = false
	arena.queue_free()
	await process_frame
	return {"seconds": game_seconds, "result": result}
