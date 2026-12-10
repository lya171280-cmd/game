extends Node
## Captures real gameplay frames to PNG. Used by CI under Xvfb:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -- --screenshot
## Written to res://docs/screenshots/ so the images land in the workspace
## (and get published with the build).

const OUT_DIR := "res://docs/screenshots/"
const SHOTS := [18, 60, 150, 260]  # frame numbers to capture

var _frame := 0
var _run: Node

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var packed: PackedScene = load("res://scenes/game/run.tscn")
	_run = packed.instantiate()
	add_child(_run)
	UI.attach_hud()

func _process(_delta: float) -> void:
	_frame += 1
	if _frame in SHOTS:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := "%sshot_%02d.png" % [OUT_DIR, _frame]
		var err := img.save_png(path)
		print("SHOT_SAVED=", path, " err=", err, " size=", img.get_size())
	if _frame >= SHOTS[-1] + 1:
		print("SCREENSHOTS_DONE=", SHOTS.size())
		get_tree().quit(0)
