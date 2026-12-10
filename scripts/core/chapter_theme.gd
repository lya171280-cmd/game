extends RefCounted
## A visual + gameplay "chapter" for the runner.
##
## Chapters rotate every N metres so a long run keeps evolving: sky palette,
## ambient light, fog, hazard density and coin value all shift together.

const THEMES := [
	{
		"id": "sunset",
		"name": "GOLDEN MILE",
		"top": Color(0.11, 0.13, 0.31),
		"horizon": Color(1.0, 0.52, 0.24),
		"sun": Color(1.0, 0.87, 0.55),
		"ambient": Color(1.0, 0.76, 0.54),
		"fog": Color(0.97, 0.65, 0.44),
		"fog_density": 0.006,
		"hazard_bias": 1.0,
		"coin_value": 25,
	},
	{
		"id": "twilight",
		"name": "NEON TWILIGHT",
		"top": Color(0.09, 0.07, 0.28),
		"horizon": Color(0.66, 0.28, 0.86),
		"sun": Color(0.55, 0.92, 1.0),
		"ambient": Color(0.72, 0.62, 1.0),
		"fog": Color(0.42, 0.24, 0.62),
		"fog_density": 0.010,
		"hazard_bias": 1.25,
		"coin_value": 35,
	},
	{
		"id": "storm",
		"name": "IRON STORM",
		"top": Color(0.06, 0.09, 0.16),
		"horizon": Color(0.32, 0.44, 0.62),
		"sun": Color(0.85, 0.95, 1.0),
		"ambient": Color(0.58, 0.68, 0.86),
		"fog": Color(0.28, 0.36, 0.5),
		"fog_density": 0.016,
		"hazard_bias": 1.5,
		"coin_value": 50,
	},
	{
		"id": "ash",
		"name": "ASH HORIZON",
		"top": Color(0.16, 0.09, 0.09),
		"horizon": Color(0.92, 0.34, 0.16),
		"sun": Color(1.0, 0.62, 0.30),
		"ambient": Color(1.0, 0.55, 0.42),
		"fog": Color(0.55, 0.22, 0.16),
		"fog_density": 0.013,
		"hazard_bias": 1.75,
		"coin_value": 65,
	},
]

const METRES_PER_CHAPTER := 420.0

static func index_for_distance(metres: float) -> int:
	return int(metres / METRES_PER_CHAPTER) % THEMES.size()

static func get_theme(index: int) -> Dictionary:
	return THEMES[clampi(index, 0, THEMES.size() - 1)]
