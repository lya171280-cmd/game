extends Node3D
## RunController — the gameplay scene ("the run").
##
## Responsibilities: wire the player, track and camera together, start/stop the
## run, react to Game signals, and end the run gracefully. Keeping this thin
## makes it easy to test with a headless harness (see tools/smoke_test.gd).

const ChapterTheme = preload("res://scripts/core/chapter_theme.gd")
const EnvironmentBuilder = preload("res://scripts/world/environment_builder.gd")

@onready var player: CharacterBody3D = $Player
@onready var track: Node3D = $Track
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var camera_rig: Node3D = $CameraRig

@export var camera_height: float = 4.2
@export var camera_distance: float = 7.4

var _shake := 0.0
var _hud_ready := false

func _ready() -> void:
	EnvironmentBuilder.build(self)
	Game.run_started.connect(_on_run_started)
	Game.run_ended.connect(_on_run_ended)
	Game.lives_changed.connect(_on_lives_changed)
	Game.chapter_changed.connect(_on_chapter_changed)
	track.obstacle_hit.connect(_on_obstacle_hit)
	track.coin_taken.connect(_on_coin_taken)
	track.chunk_cleared.connect(_on_chunk_cleared)
	player.crashed.connect(_on_player_crashed)
	player.lane_changed.connect(_on_lane_changed)
	player.jumped.connect(_on_jumped)

	UI.attach_hud()
	_hud_ready = true
	_start()

func _start() -> void:
	Game.start_run()
	track.start()
	player.input_enabled = true
	player.reset_for_new_run()

func _on_run_started() -> void:
	UI.toast("GO!")

func _on_jumped() -> void:
	pass

func _on_lane_changed(_lane: int) -> void:
	pass

func _on_chunk_cleared(_index: int) -> void:
	SaveGame.record_stat("obstacles_dodged")

func _on_coin_taken(_coin: Node3D) -> void:
	Game.collect_coin(int(Game.theme().get("coin_value", 25)))
	Audio.play_sfx("coin")

func _on_obstacle_hit(_obstacle: Node3D) -> void:
	_shake = 1.0

func _on_player_crashed(_obstacle: Node3D) -> void:
	if Game.lives > 0:
		# Non-fatal hit: get the runner back on their feet after a short beat.
		await get_tree().create_timer(0.55).timeout
		if Game.state == Game.RunState.RUNNING:
			player.reset_for_new_run()
			player.input_enabled = true
			track.active = true
			UI.toast("Ouch! %d lives left" % Game.lives, Color(1, 0.55, 0.45))
	else:
		_end_run()

func _on_lives_changed(_lives: int) -> void:
	pass

func _on_chapter_changed(_index: int, theme: Dictionary) -> void:
	EnvironmentBuilder.apply_theme(theme)
	UI.toast(str(theme.get("name", "NEW AREA")), Color(1, 0.85, 0.55))

func _on_run_ended(reason: String, final_score: int) -> void:
	track.stop()
	player.input_enabled = false
	UI.detach_hud()
	Audio.stop_music()
	Net.submit_score(final_score, Game.coins, Game.distance)
	await get_tree().create_timer(0.45).timeout
	get_tree().change_scene_to_file("res://scenes/ui/game_over.tscn")

func _end_run() -> void:
	Game.end_run("crashed")

func _process(delta: float) -> void:
	# Camera follow with a slight lateral lean toward the target lane. Keep the
	# playfield readable on portrait screens by keeping the camera close.
	var target := Vector3(player.position.x * 0.55, camera_height, camera_distance)
	camera_rig.position = camera_rig.position.lerp(target, 1.0 - exp(-6.0 * delta))
	camera_rig.rotation.z = lerp_angle(camera_rig.rotation.z, -player.position.x * 0.035, 1.0 - exp(-5.0 * delta))
	camera.rotation.x = lerp_angle(camera.rotation.x, -0.20, 1.0 - exp(-4.0 * delta))

	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 3.2)
		camera.h_offset = randf_range(-0.22, 0.22) * _shake
		camera.v_offset = randf_range(-0.18, 0.18) * _shake
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
