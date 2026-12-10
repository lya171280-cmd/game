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

enum RunState { IDLE, RUNNING, PAUSED, DEAD }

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

func start_run() -> void:
	state = RunState.RUNNING
	score = 0
	coins = 0
	lives = MAX_LIVES
	combo = 0
	combo_timer = 0.0
	speed_tier = 0
	distance = 0.0
	run_started.emit()
	score_changed.emit(score, 0)
	coins_changed.emit(coins)
	lives_changed.emit(lives)
	speed_tier_changed.emit(speed_tier, current_speed())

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

func add_distance(metres: float) -> void:
	distance += metres
	_add_score(int(metres * 10.0))
	var target_tier := int(distance / TIER_SCORE_STEP)  # distance-based steps
	if target_tier > speed_tier and current_speed() < MAX_SPEED:
		speed_tier = target_tier
		speed_tier_changed.emit(speed_tier, current_speed())

func _add_score(amount: int, apply_combo: bool = true) -> void:
	if state != RunState.RUNNING or amount == 0:
		return
	var gained := amount
	if apply_combo and combo > 1:
		gained = int(round(float(amount) * combo_multiplier()))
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
	if state != RunState.RUNNING:
		return
	lives -= 1
	lives_changed.emit(lives)
	_reset_combo()
	if lives <= 0:
		end_run("crashed")

func best_score() -> int:
	return maxi(_best_score, score)
