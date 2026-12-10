extends CharacterBody3D
## RunnerPlayer — a three-lane endless runner character.
##
## Controls:
##   • Swipe left/right (or A/D, arrows) → change lane
##   • Swipe up / tap lower half (or Space/W) → jump (double jump allowed)
##   • Swipe down (or S) → slide under high obstacles
##   • Tap left/right third of the screen → lane change (buttons mode)
##
## Physics is velocity-based against a fixed forward speed supplied by the
## level, so speed tiers from GameState feel consistent frame to frame.

signal jumped
signal landed
signal slid
signal lane_changed(lane: int)
signal crashed(obstacle: Node3D)

const LANE_WIDTH := 2.2
const LANES := [-1, 0, 1]
const LANE_LERP := 14.0
const GRAVITY := 34.0
const JUMP_VELOCITY := 12.4
const DOUBLE_JUMP_VELOCITY := 10.6
const SLIDE_TIME := 0.62
const SWIPE_MIN := 42.0  # pixels at 720-wide reference

@export var lane: int = 1
@export var model_path: NodePath = ^"Character"
@export var collider_path: NodePath = ^"Collider"

var forward_speed: float = 14.0
var input_enabled: bool = false
var is_dead: bool = false

var _lane_target_x := 0.0
var _jumps_used := 0
var _sliding := false
var _slide_left := 0.0
var _touch_start := Vector2.ZERO
var _touch_active := false
var _touch_used := false
var _anim: AnimationPlayer
var _model: Node3D
var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _base_capsule_height := 1.6
var _step_accum := 0.0

func _ready() -> void:
	_model = get_node_or_null(model_path)
	_collider = get_node_or_null(collider_path)
	if _model != null:
		_anim = _find_animation_player(_model)
		_play("idle")
	_apply_skin()
	if _collider != null and _collider.shape is CapsuleShape3D:
		_capsule = _collider.shape
		_base_capsule_height = _capsule.height
	_lane_target_x = _lane_x(lane)
	position.x = _lane_target_x

const SKIN_TINTS := {
	"default": Color(1, 1, 1),
	"mint": Color(0.55, 1.0, 0.82),
	"ember": Color(1.0, 0.45, 0.32),
	"ghost": Color(0.72, 0.82, 1.0),
}

func _apply_skin() -> void:
	if _model == null:
		return
	var tint: Color = SKIN_TINTS.get(SaveGame.equipped_skin(), Color.WHITE)
	for mesh in _find_meshes(_model):
		var mat := mesh.get_active_material(0)
		if mat is StandardMaterial3D:
			var dup: StandardMaterial3D = mat.duplicate()
			dup.albedo_color = tint
			mesh.set_surface_override_material(0, dup)

func _find_meshes(root: Node, out: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if root is MeshInstance3D:
		out.append(root)
	for child in root.get_children():
		_find_meshes(child, out)
	return out

func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _play(anim_name: String) -> void:
	if _anim != null and _anim.has_animation(anim_name):
		_anim.play(anim_name)

func _lane_x(index: int) -> float:
	var clamped := clampi(index, 0, LANES.size() - 1)
	return float(LANES[clamped]) * LANE_WIDTH

# ---------------------------------------------------------------- input ----

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or is_dead:
		return

	# Keyboard / gamepad.
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		change_lane(-1)
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		change_lane(1)
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		jump()
		return
	if event.is_action_pressed("slide"):
		slide()
		return

	# Touch: classify swipe vs tap.
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_touch_active = true
			_touch_used = false
		elif _touch_active:
			_touch_active = false
			if not _touch_used:
				_handle_tap(_touch_start)
		return
	if event is InputEventScreenDrag and _touch_active and not _touch_used:
		var delta: Vector2 = event.position - _touch_start
		if delta.length() < SWIPE_MIN:
			return
		_touch_used = true
		if absf(delta.x) > absf(delta.y):
			change_lane(1 if delta.x > 0.0 else -1)
		elif delta.y < 0.0:
			jump()
		else:
			slide()

func _handle_tap(pos: Vector2) -> void:
	var vw := float(get_viewport().get_visible_rect().size.x)
	var band := vw / 3.0
	if pos.x < band:
		change_lane(-1)
	elif pos.x > vw - band:
		change_lane(1)
	else:
		jump()

# ------------------------------------------------------------ actions ----

func change_lane(direction: int) -> void:
	var next := clampi(lane + direction, 0, LANES.size() - 1)
	if next == lane:
		return
	lane = next
	_lane_target_x = _lane_x(lane)
	lane_changed.emit(lane)
	Audio.haptic(18, 0.35)

func jump() -> void:
	if _jumps_used >= 2:
		return
	if _sliding:
		_end_slide()
	_jumps_used += 1
	velocity.y = JUMP_VELOCITY if _jumps_used == 1 else DOUBLE_JUMP_VELOCITY
	_play("jump")
	Audio.play_sfx("jump")
	Audio.haptic(22, 0.45)
	jumped.emit()

func slide() -> void:
	if _sliding or not is_on_floor():
		return
	_sliding = true
	_slide_left = SLIDE_TIME
	if _capsule != null:
		_capsule.height = _base_capsule_height * 0.5
	if _model != null:
		var tw := create_tween()
		tw.tween_property(_model, "scale:y", 0.5, 0.08)
	Audio.play_sfx("break", 0.15)
	slid.emit()

func _end_slide() -> void:
	_sliding = false
	if _capsule != null:
		_capsule.height = _base_capsule_height
	if _model != null:
		var tw := create_tween()
		tw.tween_property(_model, "scale:y", 1.0, 0.12)

# ----------------------------------------------------------- physics ----

func _physics_process(delta: float) -> void:
	var was_on_floor := is_on_floor()

	# Horizontal lane tracking (smooth, frame-rate independent).
	var new_x := lerpf(position.x, _lane_target_x, 1.0 - exp(-LANE_LERP * delta))
	position.x = new_x

	# Gravity only: the track scrolls toward us, the player stays at z = 0.
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	velocity.z = 0.0
	position.z = 0.0
	move_and_slide()

	# Landing detection: reset jumps, squash-and-stretch.
	if is_on_floor() and not was_on_floor:
		if _jumps_used > 0:
			_play("walk")
			Audio.play_sfx("land")
			Audio.haptic(12, 0.3)
			landed.emit()
		_jumps_used = 0

	# Slide timer.
	if _sliding:
		_slide_left -= delta
		if _slide_left <= 0.0:
			_end_slide()

	# Footstep SFX while running.
	if is_on_floor() and _jumps_used == 0:
		_step_accum += delta * (forward_speed / 14.0)
		if _step_accum >= 0.34:
			_step_accum = 0.0
			Audio.footstep()

func crash(obstacle: Node3D = null) -> void:
	if is_dead:
		return
	is_dead = true
	input_enabled = false
	velocity = Vector3.ZERO
	_play("static")
	Audio.play_sfx("fail")
	Audio.haptic(240, 1.0)
	crashed.emit(obstacle)
	Game.take_hit()

func reset_for_new_run() -> void:
	is_dead = false
	_jumps_used = 0
	_sliding = false
	lane = 1
	_lane_target_x = _lane_x(lane)
	position.x = _lane_target_x
	velocity = Vector3.ZERO
	if _capsule != null:
		_capsule.height = _base_capsule_height
	if _model != null:
		_model.scale = Vector3.ONE
	_play("walk")
