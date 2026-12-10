extends Control
## Game over — score breakdown, best-score celebration and quick retry.

@onready var score_label: Label = %FinalScore
@onready var best_label: Label = %BestValue
@onready var coins_label: Label = %CoinsValue
@onready var distance_label: Label = %DistanceValue
@onready var new_best: Label = %NewBest

func _ready() -> void:
	UI.detach_hud()
	var score: int = Game.score
	score_label.text = str(score)
	best_label.text = str(SaveGame.get_best_score())
	coins_label.text = str(Game.coins)
	distance_label.text = "%d m" % int(Game.distance)
	new_best.visible = score > 0 and score >= SaveGame.get_best_score()
	%RetryButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/game/run.tscn"))
	%MenuButton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	%ShareButton.pressed.connect(_on_share)
	score_label.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(score_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_share() -> void:
	var text := "I scored %d in SUN RUNNER! Can you beat it?" % Game.score
	OS.shell_open("https://twitter.com/intent/tweet?text=" + text.uri_encode())
