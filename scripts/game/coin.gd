extends Node3D
## A collectible coin. Spins and bobs; the TrackManager grants the value
## when the player's body enters its HitBox.

@export var spin_speed: float = 2.6
var _t := 0.0
var _base_y := 0.0

func _ready() -> void:
	_base_y = position.y
	_t = randf() * TAU

func _process(delta: float) -> void:
	_t += delta
	rotate_y(spin_speed * delta)
	position.y = _base_y + sin(_t * 2.4) * 0.12
