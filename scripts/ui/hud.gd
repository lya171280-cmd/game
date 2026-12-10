extends Control
## HUD — live score, combo multiplier, coins and lives during a run.
## Listens to GameState signals only; it never reads gameplay nodes.

@onready var score_label: Label = %Score
@onready var best_label: Label = %Best
@onready var coin_label: Label = %CoinCount
@onready var combo_label: Label = %Combo
@onready var hearts: HBoxContainer = %Hearts
@onready var pause_button: Button = %PauseButton

var _heart_full := "♥"
var _heart_empty := "♡"

func _ready() -> void:
	Game.score_changed.connect(_on_score)
	Game.coins_changed.connect(_on_coins)
	Game.combo_changed.connect(_on_combo)
	Game.lives_changed.connect(_on_lives)
	Game.speed_tier_changed.connect(_on_tier)
	pause_button.pressed.connect(_on_pause)
	_on_score(Game.score, 0)
	_on_coins(Game.coins)
	_on_combo(Game.combo, Game.combo_multiplier())
	_on_lives(Game.lives)
	combo_label.modulate.a = 0.0

func _on_score(score: int, delta: int) -> void:
	score_label.text = str(score)
	best_label.text = "BEST %d" % Game.best_score()
	if delta > 0:
		var tw := create_tween()
		tw.tween_property(score_label, "scale", Vector2(1.12, 1.12), 0.07)
		tw.tween_property(score_label, "scale", Vector2.ONE, 0.12)

func _on_coins(coins: int) -> void:
	coin_label.text = str(coins)

func _on_combo(combo: int, multiplier: float) -> void:
	var tw := create_tween()
	if combo <= 1:
		tw.tween_property(combo_label, "modulate:a", 0.0, 0.2)
		return
	combo_label.text = "x%.1f  •  %d STREAK" % [multiplier, combo]
	tw.tween_property(combo_label, "modulate:a", 1.0, 0.12)
	if combo % 5 == 0:
		UI.toast("STREAK x%d" % combo, Color(0.6, 1.0, 0.75))

func _on_lives(lives: int) -> void:
	for child in hearts.get_children():
		child.queue_free()
	for i in Game.MAX_LIVES:
		var l := Label.new()
		l.text = _heart_full if i < lives else _heart_empty
		l.add_theme_font_size_override("font_size", 34)
		l.add_theme_color_override("font_color", Color(1.0, 0.42, 0.45) if i < lives else Color(0.6, 0.6, 0.7))
		hearts.add_child(l)

func _on_tier(tier: int, _speed: float) -> void:
	if tier > 0:
		UI.toast("SPEED UP!", Color(1.0, 0.75, 0.35))

func _on_pause() -> void:
	var menu := PauseMenu.new()
	add_child(menu)
	get_tree().paused = true
