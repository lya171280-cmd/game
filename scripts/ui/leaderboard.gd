extends Control
## Leaderboard — top runs from the Supabase backend, with a friendly
## offline state so the screen is never broken without a network.

@onready var list: VBoxContainer = %List
@onready var status: Label = %Status

func _ready() -> void:
	%BackButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	Net.leaderboard_loaded.connect(_render)
	_refresh()

func _refresh() -> void:
	for child in list.get_children():
		child.queue_free()
	status.text = "Loading…"
	Net.fetch_leaderboard(20)
	await get_tree().create_timer(9.0).timeout
	if list.get_child_count() == 0:
		status.text = "No connection — playing offline is fine!"

func _render(entries: Array) -> void:
	for child in list.get_children():
		child.queue_free()
	if entries.is_empty():
		status.text = "No scores yet. Be the first!"
		return
	status.text = "TOP %d" % entries.size()
	var rank := 1
	for e in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var r := Label.new()
		r.text = "%02d" % rank
		r.custom_minimum_size.x = 60
		row.add_child(r)
		var n := Label.new()
		n.text = str(e.get("player_name", "Runner"))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var s := Label.new()
		s.text = str(e.get("score", 0))
		row.add_child(s)
		for l in row.get_children():
			(l as Label).add_theme_font_size_override("font_size", 26)
		list.add_child(row)
		rank += 1
