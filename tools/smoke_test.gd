extends SceneTree
## Headless smoke test — run with:
##   godot --headless --path . --script tools/smoke_test.gd
##
## Verifies: project loads, every scene instantiates, all scripts parse, the
## save system round-trips, and the run controllers tick without errors.
## Exits with code 0 on success, 1 on any failure.

var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	print("== SUN RUNNER smoke test ==")
	_check_scenes()
	_check_save_roundtrip()
	await process_frame
	_check_run_tick()
	_report()

func _ok(label: String) -> void:
	checks += 1
	print("  PASS  ", label)

func _fail(label: String, detail: String = "") -> void:
	checks += 1
	failures.append(label + (": " + detail if detail != "" else ""))
	printerr("  FAIL  ", label, " ", detail)

func _check_scenes() -> void:
	var paths := [
		"res://scenes/boot.tscn",
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/game_over.tscn",
		"res://scenes/ui/leaderboard.tscn",
		"res://scenes/ui/settings.tscn",
		"res://scenes/ui/touch_controls.tscn",
		"res://scenes/game/run.tscn",
		"res://scenes/game/player.tscn",
		"res://scenes/game/track_chunk.tscn",
		"res://scenes/game/coin.tscn",
		"res://scenes/game/obstacle_gate.tscn",
		"res://scenes/game/obstacle_block.tscn",
		"res://scenes/game/obstacle_spike.tscn",
	]
	for p in paths:
		if not ResourceLoader.exists(p):
			_fail("scene missing", p)
			continue
		var packed: PackedScene = load(p)
		if packed == null:
			_fail("scene failed to load", p)
			continue
		var inst = packed.instantiate()
		if inst == null:
			_fail("scene failed to instantiate", p)
			continue
		_ok("scene " + p.get_file())
		inst.free()

func _check_save_roundtrip() -> void:
	var before := SaveGame.coin_bank()
	SaveGame.add_coins(7)
	if SaveGame.coin_bank() != before + 7:
		_fail("save: add_coins")
	else:
		_ok("save: add_coins")
	SaveGame.save_profile()
	SaveGame.load_profile()
	if SaveGame.coin_bank() != before + 7:
		_fail("save: persistence round-trip")
	else:
		_ok("save: persistence round-trip")
	SaveGame.set_best_score(1234)
	SaveGame.load_profile()
	if SaveGame.get_best_score() != 1234:
		_fail("save: best score persisted")
	else:
		_ok("save: best score persisted")

func _check_run_tick() -> void:
	var run_scene: PackedScene = load("res://scenes/game/run.tscn")
	var run = run_scene.instantiate()
	root.add_child(run)
	await process_frame
	if run.get_node_or_null("Track") == null:
		_fail("run: Track node missing")
	else:
		_ok("run: Track node present")
	var track = run.get_node("Track")
	if track.chunks.size() != 7:
		_fail("run: chunk pool size", str(track.chunks.size()))
	else:
		_ok("run: 7 chunks spawned")
	# Simulate 2 seconds of play at 60 Hz.
	for i in 120:
		track._physics_process(1.0 / 60.0)
	if Game.distance <= 0.0:
		_fail("run: distance did not advance")
	else:
		_ok("run: distance advanced (%.1f m)" % Game.distance)
	if Game.score <= 0:
		_fail("run: score did not advance")
	else:
		_ok("run: score advanced (%d)" % Game.score)
	var coins_before := Game.coins
	track._on_coin_body(run.get_node("Player"), run.get_node("Player"))
	if Game.coins <= 0:
		_fail("run: coin collection")
	else:
		_ok("run: coin collection")
	run.queue_free()
	await process_frame

func _report() -> void:
	print("== %d checks, %d failures ==" % [checks, failures.size()])
	for f in failures:
		printerr("FAILED: ", f)
	print("SMOKE_TEST_RESULT=%s" % ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)
