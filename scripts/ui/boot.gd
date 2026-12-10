extends Control
## Boot — warm the resource cache, then hand off to the main menu.
## Keeps the very first scene cheap so cold starts stay fast on Android.

@onready var status: Label = $Center/Box/Status
@onready var bar: ProgressBar = $Center/Box/Bar

const WARMUP := [
	"res://scenes/game/run.tscn",
	"res://scenes/ui/main_menu.tscn",
	"res://scenes/ui/hud.tscn",
	"res://scenes/ui/game_over.tscn",
]

func _ready() -> void:
	# CI / local test hook: `godot --headless --path . -- --smoke-test`
	if "--smoke-test" in OS.get_cmdline_user_args():
		_run_smoke_test.call_deferred()
		return
	if "--screenshot" in OS.get_cmdline_user_args():
		_take_screenshots.call_deferred()
		return
	bar.max_value = float(WARMUP.size())
	var done := 0
	for path in WARMUP:
		status.text = "Loading %s" % path.get_file().get_basename()
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path)
			while true:
				var progress := []
				var s := ResourceLoader.load_threaded_get_status(path, progress)
				if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					await get_tree().process_frame
					continue
				break
		done += 1
		bar.value = float(done)
		await get_tree().process_frame
	status.text = "Ready"
	await get_tree().create_timer(0.25).timeout
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _run_smoke_test() -> void:
	await get_tree().process_frame
	var err := get_tree().change_scene_to_file("res://tools/smoke_test.tscn")
	print("SMOKE_BOOT_ERR=", err)
	if err != OK:
		print("SMOKE_TEST_RESULT=FAIL (could not load smoke scene)")
		get_tree().quit(1)
		return

func _take_screenshots() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://tools/screenshot.tscn")
