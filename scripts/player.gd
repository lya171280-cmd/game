extends CharacterBody2D
## Player runner: auto-runs in place while the world scrolls.
## Double jump, walk animation from Kenney character frames.

signal died

const GRAVITY := 2800.0
const JUMP_VELOCITY := -1200.0
const DOUBLE_JUMP_VELOCITY := -1000.0

var main: Node2D = null
var alive := true
var jumps := 0
var sprite: Sprite2D = null
var walk_frames: Array[Texture2D] = []
var jump_frame: Texture2D = null
var frame_index := 0
var frame_timer := 0.0


func setup(main_ref: Node2D, frames: Array[Texture2D], jump_tex: Texture2D) -> void:
	main = main_ref
	walk_frames = frames
	jump_frame = jump_tex

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64.0, 104.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -56.0)
	add_child(shape)

	sprite = Sprite2D.new()
	if walk_frames.size() > 0:
		sprite.texture = walk_frames[0]
		_fit_sprite(120.0)
	add_child(sprite)


func _fit_sprite(target_height: float) -> void:
	if sprite.texture == null:
		return
	var h := float(sprite.texture.get_height())
	if h > 0.0:
		sprite.scale = Vector2.ONE * (target_height / h)
	# Anchor feet to origin.
	sprite.offset = Vector2.ZERO
	sprite.position = Vector2(0.0, -target_height * 0.5 - 4.0)


func _physics_process(delta: float) -> void:
	if not alive:
		velocity.y += GRAVITY * delta
		move_and_slide()
		return

	velocity.y += GRAVITY * delta
	move_and_slide()

	if is_on_floor():
		jumps = 0

	# Animate
	if is_on_floor() and walk_frames.size() > 0:
		frame_timer += delta
		if frame_timer >= 0.11:
			frame_timer = 0.0
			frame_index = (frame_index + 1) % walk_frames.size()
			sprite.texture = walk_frames[frame_index]
	elif jump_frame != null and sprite.texture != jump_frame and not is_on_floor():
		sprite.texture = jump_frame

	# Hit obstacles?
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider != null and collider.is_in_group("obstacle") and alive:
			_die()
			return

	# Fell off the world
	if position.y > 900.0 and alive:
		_die()


func jump() -> void:
	if not alive or main == null:
		return
	if is_on_floor() or jumps == 0:
		velocity.y = JUMP_VELOCITY
		jumps = 1
		main.play_sfx("jump")
	elif jumps == 1:
		velocity.y = DOUBLE_JUMP_VELOCITY
		jumps = 2
		main.play_sfx("jump2")
		# little flip effect
		if sprite != null:
			var tw := create_tween()
			tw.tween_property(sprite, "rotation", TAU, 0.35).from(0.0)


func _die() -> void:
	if not alive:
		return
	alive = false
	died.emit()
	if main != null:
		main.play_sfx("hit")
	if sprite != null:
		sprite.modulate = Color(1.0, 0.45, 0.45)
	velocity.y = -700.0
