class_name TrackChunk
extends Node3D
## A single recyclable piece of track.
##
## Chunks tile along +Z (the player runs toward -Z, so the world scrolls by).
## Each chunk owns its own floor segments, coins and obstacles; TrackManager
## recycles chunks by moving them forward again once they pass the player.

const LENGTH := 24.0

var obstacles: Array[Node3D] = []
var coins: Array[Node3D] = []
var cleared: bool = false

func setup(length_scale: float = 1.0) -> void:
	pass

func mark_cleared() -> void:
	## Called when the chunk falls fully behind the camera: bank the dodge combo.
	if cleared:
		return
	cleared = true

func reset_chunk() -> void:
	cleared = false
	for o in obstacles:
		if is_instance_valid(o):
			o.queue_free()
	obstacles.clear()
	for c in coins:
		if is_instance_valid(c):
			c.queue_free()
	coins.clear()
