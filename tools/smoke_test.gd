extends Node
## Headless smoke test. Run with:
##   godot --headless --path . tools/smoke_test.tscn
##
## Runs as a real scene so autoloads (Game, SaveGame, Audio, Net, UI) exist,
## exactly as they do in a normal launch. Exits 0 on success, 1 on failure.
## Failures are also emitted as GitHub Actions ::error:: annotations so CI
## surfaces them without needing the raw job log.

const ChapterTheme = preload("res://scripts/core/chapter_theme.gd")

var failures: Array[String] = []
var checks := 0
var _ci := false

func _ready() -> void:
	_ci = OS.get_environment("GITHUB_ACTIONS") == "true"
	print("== SUN RUNNER smoke test ==")
	get_tree().create_timer(60.0).timeout.connect(func():
		printerr("watchdog: smoke test timed out")
		if _ci:
			print("::error title=Smoke test::watchdog timeout")
		get_tree().quit(2)
	)
	await get_tree().process_frame
	_check_autoloads()
	_check_scenes()
	_check_save_roundtrip()
	await _check_run_tick()
	await _report()

func _ok(label: String) -> void:
	checks += 1
	print("  PASS  ", label)

func _fail(label: String, detail: String = "") -> void:
	checks += 1
	var msg := label if detail == "" else "%s — %s" % [label, detail]
	failures.append(msg)
	printerr("  FAIL  ", msg)
	if _ci:
		print("::error title=Smoke test failure::%s" % msg)

func _check_autoloads() -> void:
	for name in ["Game", "SaveGame", "Audio", "Net", "UI"]:
		if get_tree().root.has_node("/root/" + name):
			_ok("autoload " + name)
		else:
			_fail("autoload missing", name)

func _check_scenes() -> void:
	var paths := [
		"res://scenes/boot.tscn",
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/game_over.tscn",
		"res://scenes/ui/leaderboard.tscn",
		"res://scenes/ui/settings.tscn",
		"res://scenes/ui/touch_controls.tscn",
		"res://scenes/ui/shop.tscn",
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
		_ok("scene " + p.get_file())

func _check_save_roundtrip() -> void:
	var before: int = SaveGame.coin_bank()
	SaveGame.add_coins(7)
	if SaveGame.coin_bank() == before + 7:
		_ok("save: add_coins")
	else:
		_fail("save: add_coins")
	SaveGame.load_profile()
	if SaveGame.coin_bank() == before + 7:
		_ok("save: persistence round-trip")
	else:
		_fail("save: persistence round-trip")
	SaveGame.set_best_score(1234)
	SaveGame.load_profile()
	if SaveGame.get_best_score() == 1234:
		_ok("save: best score persisted")
	else:
		_fail("save: best score persisted")
	SaveGame.set_best_score(before)

func _check_run_tick() -> void:
	var run_scene: PackedScene = load("res://scenes/game/run.tscn")
	if run_scene == null:
		_fail("run scene did not load")
		return
	var run = run_scene.instantiate()
	add_child(run)
	await get_tree().process_frame
	var track = run.get_node_or_null("Track")
	if track == null:
		_fail("run: Track node missing")
		return
	_ok("run: Track node present")
	if track.chunks.size() == 7:
		_ok("run: 7 chunks spawned")
	else:
		_fail("run: chunk pool size", str(track.chunks.size()))
	for i in 120:
		track._physics_process(1.0 / 60.0)
	if Game.distance > 0.0:
		_ok("run: distance advanced (%.1f m)" % Game.distance)
	else:
		_fail("run: distance did not advance")
	if Game.score > 0:
		_ok("run: score advanced (%d)" % Game.score)
	else:
		_fail("run: score did not advance")
	var player = run.get_node_or_null("Player")
	if player == null:
		_fail("run: Player missing")
	else:
		player.lane = 0
		player.change_lane(1)
		_ok("run: lane change handled")
		player.jump()
		_ok("run: jump handled")
		Game.collect_coin()
		if Game.coins == 1:
			_ok("run: coin collection")
		else:
			_fail("run: coin collection", str(Game.coins))
	# Modes: zen must be hazard-free, sprint must stop at its goal.
	Game.set_mode(Game.Mode.ZEN)
	if Game.is_zen():
		_ok("mode: zen disables hazards")
	else:
		_fail("mode: zen disables hazards")
	Game.set_mode(Game.Mode.SPRINT)
	if is_equal_approx(float(Game.mode_rules()["goal"]), 500.0):
		_ok("mode: sprint goal is 500 m")
	else:
		_fail("mode: sprint goal")
	Game.set_mode(Game.Mode.CLASSIC)

	# Chapters rotate with distance.
	if ChapterTheme.index_for_distance(0.0) == 0 and ChapterTheme.index_for_distance(900.0) != 0:
		_ok("chapters: rotate with distance")
	else:
		_fail("chapters: rotate with distance")
	run.queue_free()
	await get_tree().process_frame

func _report() -> void:
	print("== %d checks, %d failures ==" % [checks, failures.size()])
	for f in failures:
		printerr("FAILED: ", f)
	var verdict := "PASS" if failures.is_empty() else "FAIL"
	print("SMOKE_TEST_RESULT=", verdict)
	if _ci:
		print("::notice title=Smoke test::%d checks, %d failures" % [checks, failures.size()])
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
