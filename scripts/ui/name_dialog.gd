class_name NameDialog
extends Control
## Small modal used to change the runner's display name.

signal submitted(new_name: String)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var title := Label.new()
	title.text = "RUNNER NAME"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var edit := LineEdit.new()
	edit.text = Net.player_name
	edit.max_length = 18
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.add_theme_font_size_override("font_size", 30)
	box.add_child(edit)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var ok := Button.new()
	ok.text = "SAVE"
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok)

	cancel.pressed.connect(queue_free)
	ok.pressed.connect(func():
		var cleaned := edit.text.strip_edges()
		if cleaned != "":
			submitted.emit(cleaned)
		queue_free()
	)
	edit.grab_focus()
