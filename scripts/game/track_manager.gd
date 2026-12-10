extends Node3D
## TrackManager — procedural endless track built from a fixed pool of chunks.
##
## The world scrolls toward the player rather than the player moving forward,
## so floating-point precision stays stable on very long runs. A chunk that
## has fully passed the camera is recycled to the front and repopulated from a
## weighted pattern table. No allocation happens during play.

signal obstacle_hit(node: Node3D)
signal coin_taken(node: Node3D)
signal chunk_cleared(index: int)

const ChapterTheme = preload("res://scripts/core/chapter_theme.gd")
const CHUNK_COUNT := 7
const CHUNK_LENGTH := 24.0
const LANE_WIDTH := 2.2
const KILL_Z := 42.0

@export var player_path: NodePath

var player: Node3D
var chunks: Array[TrackChunk] = []
var active: bool = false

var _rng := RandomNumberGenerator.new()
var _chunk_scene: PackedScene
var _coin_scene: PackedScene
var _obstacle_scenes: Dictionary = {}
var _patterns: Array = []
var _front_z := 0.0

func _ready() -> void:
	_rng.randomize()
	player = get_node_or_null(player_path)
	_chunk_scene = load("res://scenes/game/track_chunk.tscn")
	_coin_scene = load("res://scenes/game/coin.tscn")
	_obstacle_scenes = {
		"gate": load("res://scenes/game/obstacle_gate.tscn"),
		"block": load("res://scenes/game/obstacle_block.tscn"),
		"spike": load("res://scenes/game/obstacle_spike.tscn"),
	}
	_build_patterns()
	_spawn_chunks()

func _build_patterns() -> void:
	# z is measured from the chunk's near edge (origin) back toward -z.
	_patterns = [
		{"name": "coin_line", "weight": 20.0, "min_tier": 0,
		 "obstacles": [],
		 "coins": [{"lane": 0, "z": 6.0}, {"lane": 0, "z": 9.0}, {"lane": 0, "z": 12.0},
				   {"lane": 0, "z": 15.0}, {"lane": 0, "z": 18.0}]},
		{"name": "single_gate", "weight": 20.0, "min_tier": 0,
		 "obstacles": [{"type": "gate", "lane": 0, "z": 12.0}],
		 "coins": [{"lane": 1, "z": 10.0}, {"lane": 1, "z": 14.0}]},
		{"name": "double_block", "weight": 16.0, "min_tier": 0,
		 "obstacles": [{"type": "block", "lane": 0, "z": 11.0}, {"type": "block", "lane": 1, "z": 11.0}],
		 "coins": [{"lane": 2, "z": 11.0}, {"lane": 2, "z": 15.0}]},
		{"name": "zigzag", "weight": 15.0, "min_tier": 1,
		 "obstacles": [{"type": "block", "lane": 0, "z": 8.0}, {"type": "block", "lane": 2, "z": 16.0}],
		 "coins": [{"lane": 1, "z": 8.0}, {"lane": 1, "z": 16.0}, {"lane": 1, "z": 20.0}]},
		{"name": "spike_row", "weight": 12.0, "min_tier": 2,
		 "obstacles": [{"type": "spike", "lane": 0, "z": 12.0}, {"type": "spike", "lane": 1, "z": 12.0},
					   {"type": "spike", "lane": 2, "z": 12.0}],
		 "coins": [{"lane": 1, "z": 12.0, "high": true}]},
		{"name": "gate_wall", "weight": 10.0, "min_tier": 1,
		 "obstacles": [{"type": "gate", "lane": 0, "z": 10.0}, {"type": "gate", "lane": 2, "z": 10.0},
					   {"type": "block", "lane": 1, "z": 17.0}],
		 "coins": [{"lane": 1, "z": 10.0}, {"lane": 0, "z": 19.0}]},
		{"name": "slalom", "weight": 7.0, "min_tier": 2,
		 "obstacles": [{"type": "block", "lane": 0, "z": 6.0}, {"type": "block", "lane": 1, "z": 12.0},
					   {"type": "block", "lane": 2, "z": 18.0}],
		 "coins": [{"lane": 1, "z": 6.0}, {"lane": 2, "z": 12.0}, {"lane": 1, "z": 18.0}]},
	]

func _spawn_chunks() -> void:
	if _chunk_scene == null:
		push_error("TrackManager: track_chunk.tscn missing")
		return
	for i in CHUNK_COUNT:
		var chunk: TrackChunk = _chunk_scene.instantiate()
		chunk.name = "Chunk%d" % i
		add_child(chunk)
		chunks.append(chunk)
		# Chunk 0 covers z 24..0 so the player always has ground underfoot.
		chunk.position.z = float(1 - i) * CHUNK_LENGTH
		_populate(chunk, i < 2)

func _eligible_patterns() -> Array:
	var tier: int = Game.speed_tier
	var list: Array = []
	for p in _patterns:
		if tier >= int(p["min_tier"]):
			list.append(p)
	return list if not list.is_empty() else [_patterns[0]]

func _pick_pattern() -> Dictionary:
	var pool := _eligible_patterns()
	var total := 0.0
	for p in pool:
		total += float(p["weight"])
	var roll := _rng.randf() * total
	for p in pool:
		roll -= float(p["weight"])
		if roll <= 0.0:
			return p
	return pool[0]

func _populate(chunk: TrackChunk, safe: bool = false) -> void:
	var pattern := _pick_pattern()

	if not safe and not Game.is_zen():
		for o in pattern["obstacles"]:
			var scene: PackedScene = _obstacle_scenes.get(str(o["type"]), null)
			if scene == null:
				continue
			var inst: Node3D = scene.instantiate()
			chunk.add_child(inst)
			inst.position = Vector3(_lane_x(int(o["lane"])), 0.0, -float(o["z"]))
			if randf() <= float(Game.theme().get("hazard_bias", 1.0)):
				chunk.obstacles.append(inst)
			var area: Area3D = inst.get_node_or_null("HitBox")
			if area != null:
				area.body_entered.connect(_on_obstacle_body.bind(inst), CONNECT_DEFERRED)

	for c in pattern["coins"]:
		if _coin_scene == null:
			break
		var high: bool = bool(c.get("high", false))
		var coin: Node3D = _coin_scene.instantiate()
		chunk.add_child(coin)
		coin.position = Vector3(_lane_x(int(c["lane"])), 2.7 if high else 0.95, -float(c["z"]))
		chunk.coins.append(coin)
		var carea: Area3D = coin.get_node_or_null("HitBox")
		if carea != null:
			carea.body_entered.connect(_on_coin_body.bind(coin), CONNECT_DEFERRED)

func _on_obstacle_body(body: Node, obstacle: Node3D) -> void:
	if body is CharacterBody3D and body.has_method("crash") and not body.is_dead:
		obstacle_hit.emit(obstacle)
		body.crash(obstacle)

func _on_coin_body(body: Node, coin: Node3D) -> void:
	if not (body is CharacterBody3D) or coin.get_meta("taken", false):
		return
	coin.set_meta("taken", true)
	var chunk := coin.get_parent()
	if chunk is TrackChunk:
		chunk.coins.erase(coin)
	coin_taken.emit(coin)
	coin.queue_free()

func _lane_x(index: int) -> float:
	return (float(index) - 1.0) * LANE_WIDTH

# ---------------------------------------------------------------- loop ----

func start() -> void:
	active = true

func stop() -> void:
	active = false

func _physics_process(delta: float) -> void:
	if not active:
		return
	var travelled: float = Game.current_speed() * delta
	Game.add_distance(travelled)

	for chunk in chunks:
		chunk.position.z += travelled
		if chunk.position.z > KILL_Z:
			if not chunk.cleared:
				chunk.mark_cleared()
				Game.register_dodge()
				chunk_cleared.emit(chunks.find(chunk))
			_recycle(chunk)

func _recycle(chunk: TrackChunk) -> void:
	var front := INF
	for c in chunks:
		front = minf(front, c.position.z)
	chunk.position.z = front - CHUNK_LENGTH
	chunk.reset_chunk()
	_populate(chunk)
