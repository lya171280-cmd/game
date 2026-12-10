extends Node
## GameState — the single source of truth for a run.
##
## Holds the run score, combo/streak multipliers, coin count, lives and the
## current difficulty tier. Gameplay nodes read from this and emit signals;
## the HUD listens. No node polls another node directly.

signal run_started
signal run_ended(reason: String, final_score: int)
signal score_changed(score: int, delta: int)
signal combo_changed(combo: int, multiplier: float)
signal coins_changed(coins: int)
signal lives_changed(lives: int)
signal speed_tier_changed(tier: int, speed: float)
signal chapter_changed(index: int, theme: Dictionary)

enum RunState { IDLE, RUNNING, PAUSED, DEAD }
enum Mode { CLASSIC, SPRINT, ZEN }

## Mode rules. CLASSIC = endless with lives; SPRINT = 500 m time attack,
## hard crash (one life) and 25% score bonus; ZEN = no hazards, no lives.
const MODES := {
	Mode.CLASSIC: {"id": "classic", "name": "CLASSIC", "lives": 3, "hazards": true, "goal": 0.0, "score_bonus": 1.0},
	Mode.SPRINT: {"id": "sprint", "name": "SPRINT 500M", "lives": 1, "hazards": true, "goal": 500.0, "score_bonus": 1.25},
	Mode.ZEN: {"id": "zen", "name": "ZEN", "lives": 99, "hazards": false, "goal": 0.0, "score_bonus": 0.75},
}

const ChapterTheme = preload("res://scripts/core/chapter_theme.gd")

const BASE_SPEED := 14.0
const MAX_SPEED := 46.0
const SPEED_PER_TIER := 4.0
const TIER_SCORE_STEP := 220
const MAX_LIVES := 3
const COMBO_TIMEOUT := 3.0

var state: RunState = RunState.IDLE
var score: int = 0
var coins: int = 0
var lives: int = MAX_LIVES
var combo: int = 0
var combo_timer: float = 0.0
var speed_tier: int = 0
var chapter: int = 0
var mode: int = Mode.CLASSIC
var distance: float = 0.0

var _best_score: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_best_score = SaveGame.get_best_score()

func _process(delta: float) -> void:
	if state != RunState.RUNNING:
		return
	if combo > 0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			_reset_combo()

func set_mode(new_mode: int) -> void:
	mode = clampi(new_mode, 0, MODES.size() - 1)

func mode_rules() -> Dictionary:
	return MODES.get(mode, MODES[Mode.CLASSIC])

func is_zen() -> bool:
	return bool(mode_rules()["hazards"]) == false

func start_run() -> void:
	state = RunState.RUNNING
	lives = int(mode_rules()["lives"])
	score = 0
	coins = 0
	lives = int(mode_rules()["lives"])
	combo = 0
	combo_timer = 0.0
	speed_tier = 0
	chapter = 0
	distance = 0.0
	run_started.emit()
	score_changed.emit(score, 0)
	coins_changed.emit(coins)
	lives_changed.emit(lives)
	speed_tier_changed.emit(speed_tier, current_speed())
	chapter_changed.emit(0, ChapterTheme.get_theme(0))

func end_run(reason: String = "crashed") -> void:
	if state == RunState.DEAD:
		return
	state = RunState.DEAD
	var new_best := score > _best_score
	if new_best:
		_best_score = score
		SaveGame.set_best_score(score)
	SaveGame.add_coins(coins)
	SaveGame.register_run(score, coins, distance)
	run_ended.emit(reason, score)

func current_speed() -> float:
	return minf(BASE_SPEED + float(speed_tier) * SPEED_PER_TIER, MAX_SPEED)

func theme() -> Dictionary:
	return ChapterTheme.get_theme(chapter)

func add_distance(metres: float) -> void:
	distance += metres
	_add_score(int(metres * 10.0))
	# SPRINT ends when the goal distance is reached.
	var goal := float(mode_rules()["goal"])
	if goal > 0.0 and distance >= goal:
		end_run("finished")
		return
	var next_chapter: int = ChapterTheme.index_for_distance(distance)
	if next_chapter != chapter:
		chapter = next_chapter
		chapter_changed.emit(chapter, theme())
	var target_tier := int(distance / TIER_SCORE_STEP)  # distance-based steps
	if target_tier > speed_tier and current_speed() < MAX_SPEED:
		speed_tier = target_tier
		speed_tier_changed.emit(speed_tier, current_speed())

func _add_score(amount: int, apply_combo: bool = true) -> void:
	if state != RunState.RUNNING or amount == 0:
		return
	var gained := int(round(float(amount) * float(mode_rules()["score_bonus"])))
	if apply_combo and combo > 1:
		gained = int(round(float(gained) * combo_multiplier()))
	score += gained
	score_changed.emit(score, gained)

func collect_coin(value: int = 25) -> void:
	if state != RunState.RUNNING:
		return
	coins += 1
	coins_changed.emit(coins)
	_add_score(value)

func register_dodge() -> void:
	## Called when the player clears an obstacle without touching it.
	if state != RunState.RUNNING:
		return
	combo += 1
	combo_timer = COMBO_TIMEOUT
	_add_score(10, false)
	combo_changed.emit(combo, combo_multiplier())

func combo_multiplier() -> float:
	return 1.0 + minf(float(combo) * 0.1, 2.0)

func _reset_combo() -> void:
	if combo == 0:
		return
	combo = 0
	combo_timer = 0.0
	combo_changed.emit(combo, combo_multiplier())

func take_hit() -> void:
	if state != RunState.RUNNING or is_zen():
		return
	lives -= 1
	lives_changed.emit(lives)
	_reset_combo()
	if lives <= 0:
		end_run("crashed")

func best_score() -> int:
	return maxi(_best_score, score)
