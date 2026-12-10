extends Node3D
## Base behaviour for every hazard. Optional gentle idle motion keeps
## gates and spikes readable from a distance on small screens.

@export var bob_amplitude: float = 0.0
@export var bob_speed: float = 2.0

var _t := 0.0
var _base_y := 0.0

func _ready() -> void:
	_base_y = position.y
	_t = randf() * TAU

func _process(delta: float) -> void:
	if bob_amplitude <= 0.0:
		return
	_t += delta * bob_speed
	position.y = _base_y + sin(_t) * bob_amplitude
