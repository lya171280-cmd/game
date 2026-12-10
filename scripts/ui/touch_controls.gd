extends Control
## Optional on-screen buttons for players who prefer them to swiping.
## Enabled from Settings → Control scheme. Buttons emit the matching input
## actions so the player controller stays single-source.

@onready var left: Button = %LeftButton
@onready var right: Button = %RightButton
@onready var jump: Button = %JumpButton
@onready var slide: Button = %SlideButton

func _ready() -> void:
	visible = str(SaveGame.get_setting("control_mode", "swipe")) == "buttons"
	left.button_down.connect(func(): _send("move_left"))
	right.button_down.connect(func(): _send("move_right"))
	jump.button_down.connect(func(): _send("jump"))
	slide.button_down.connect(func(): _send("slide"))

func _send(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
