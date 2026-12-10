extends CanvasLayer
## UIRouter — owns the HUD, pause menu and toast layer.
##
## Kept as an autoload CanvasLayer so UI survives scene swaps and stays on top.
## Gameplay emits signals on Game; this node renders them. Screens (menu, game
## over) live in their own scenes and are pushed/popped via change_scene_to_file
## from Game/Menu code, never from here.

const HUD_SCENE := "res://scenes/ui/hud.tscn"

var hud: Control
var toast_root: VBoxContainer

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	toast_root = VBoxContainer.new()
	toast_root.name = "Toasts"
	toast_root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_root.offset_top = 96
	toast_root.add_theme_constant_override("separation", 8)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_root)

func attach_hud() -> void:
	if hud != null and is_instance_valid(hud):
		return
	if not ResourceLoader.exists(HUD_SCENE):
		return
	var packed: PackedScene = load(HUD_SCENE)
	hud = packed.instantiate()
	add_child(hud)

func detach_hud() -> void:
	if hud != null and is_instance_valid(hud):
		hud.queue_free()
		hud = null

func toast(text: String, color: Color = Color(1, 0.92, 0.55)) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.modulate.a = 0.0
	toast_root.add_child(label)
	var tw := create_tween()
	tw.set_parallel(false)
	tw.tween_property(label, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.1)
	tw.tween_property(label, "modulate:a", 0.0, 0.4)
	tw.tween_callback(label.queue_free)
