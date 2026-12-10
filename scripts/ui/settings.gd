extends Control
## Settings — audio, haptics and control scheme, persisted through SaveGame.

func _ready() -> void:
	%BackButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	%MusicToggle.button_pressed = bool(SaveGame.get_setting("music", true))
	%SfxToggle.button_pressed = bool(SaveGame.get_setting("sfx", true))
	%HapticsToggle.button_pressed = bool(SaveGame.get_setting("haptics", true))
	%ControlMode.add_item("Swipe / tap")
	%ControlMode.add_item("On-screen buttons")
	var mode := str(SaveGame.get_setting("control_mode", "swipe"))
	%ControlMode.selected = 0 if mode == "swipe" else 1

	%MusicToggle.toggled.connect(func(on: bool):
		SaveGame.set_setting("music", on)
		Audio.apply_settings()
	)
	%SfxToggle.toggled.connect(func(on: bool):
		SaveGame.set_setting("sfx", on)
		Audio.apply_settings()
		Audio.play_sfx("coin")
	)
	%HapticsToggle.toggled.connect(func(on: bool):
		SaveGame.set_setting("haptics", on)
		Audio.apply_settings()
		Audio.haptic(40, 0.7)
	)
	%ControlMode.item_selected.connect(func(idx: int):
		SaveGame.set_setting("control_mode", "swipe" if idx == 0 else "buttons")
	)
	%ResetButton.pressed.connect(_confirm_reset)

func _confirm_reset() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = "Erase best score, coins and unlocks?"
	dlg.title = "RESET PROGRESS"
	add_child(dlg)
	dlg.confirmed.connect(func():
		SaveGame.reset_progress()
		UI.toast("Progress reset")
		dlg.queue_free()
	)
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered()
