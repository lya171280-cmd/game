extends Control
## Main menu — best score, coin bank, and the doors into every other screen.

@onready var best_label: Label = %BestScore
@onready var coin_label: Label = %Coins
@onready var name_label: Label = %RunnerName
@onready var play_button: Button = %PlayButton

func _ready() -> void:
	UI.detach_hud()
	best_label.text = str(SaveGame.get_best_score())
	coin_label.text = str(SaveGame.coin_bank())
	name_label.text = Net.player_name
	Net.status_changed.connect(_on_net_status)
	%PlayButton.pressed.connect(_on_play)
	%LeaderboardButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/leaderboard.tscn"))
	%SettingsButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/settings.tscn"))
	%NameButton.pressed.connect(_on_rename)
	_on_net_status(Net.is_online())
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)

func _on_net_status(online: bool) -> void:
	%OnlineBadge.text = "ONLINE" if online else "OFFLINE"
	%OnlineBadge.modulate = Color(0.45, 1.0, 0.6) if online else Color(1, 0.65, 0.45)

func _on_play() -> void:
	Audio.play_sfx("break", 0.05)
	get_tree().change_scene_to_file("res://scenes/game/run.tscn")

func _on_rename() -> void:
	var dialog := NameDialog.new()
	add_child(dialog)
	dialog.submitted.connect(func(new_name: String):
		Net.set_player_name(new_name)
		name_label.text = Net.player_name
	)
