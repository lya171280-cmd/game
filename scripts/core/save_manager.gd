extends Node
## SaveManager — persistent player profile (best score, coin bank, settings).
##
## Stored as JSON in user://sun_runner_profile.json so it works on Android,
## desktop and in headless CI. Writes are atomic (tmp file + rename).

const SAVE_PATH := "user://sun_runner_profile.json"
const SAVE_TMP := "user://sun_runner_profile.json.tmp"
const PROFILE_VERSION := 1

var data: Dictionary = {}

func _ready() -> void:
	load_profile()

func _defaults() -> Dictionary:
	return {
		"version": PROFILE_VERSION,
		"best_score": 0,
		"coin_bank": 0,
		"total_runs": 0,
		"total_distance": 0.0,
		"best_distance": 0.0,
		"settings": {
			"music": true,
			"sfx": true,
			"haptics": true,
			"control_mode": "swipe", # "swipe" | "buttons"
		},
		"unlocks": {
			"skins_owned": ["default"],
			"skin_equipped": "default",
		},
		"stats": {
			"coins_collected": 0,
			"obstacles_dodged": 0,
			"best_combo": 0,
		},
	}

func load_profile() -> void:
	data = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		push_warning("SaveManager: cannot open save file, using defaults")
		return
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: corrupt save, using defaults")
		return
	# Shallow-merge dictionaries so future versions stay readable.
	for key in data.keys():
		if parsed.has(key):
			if typeof(data[key]) == TYPE_DICTIONARY and typeof(parsed[key]) == TYPE_DICTIONARY:
				data[key].merge(parsed[key], true)
			else:
				data[key] = parsed[key]
	data["version"] = PROFILE_VERSION

func save_profile() -> void:
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write save file")
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("sun_runner_profile.json.tmp"):
		dir.rename("sun_runner_profile.json.tmp", "sun_runner_profile.json")

func get_best_score() -> int:
	return int(data.get("best_score", 0))

func set_best_score(value: int) -> void:
	data["best_score"] = value
	save_profile()

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	data["coin_bank"] = int(data.get("coin_bank", 0)) + amount
	data["stats"]["coins_collected"] = int(data["stats"].get("coins_collected", 0)) + amount
	save_profile()

func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if int(data.get("coin_bank", 0)) < amount:
		return false
	data["coin_bank"] = int(data["coin_bank"]) - amount
	save_profile()
	return true

func coin_bank() -> int:
	return int(data.get("coin_bank", 0))

func register_run(score: int, coins: int, distance: float) -> void:
	data["total_runs"] = int(data.get("total_runs", 0)) + 1
	data["total_distance"] = float(data.get("total_distance", 0.0)) + distance
	data["best_distance"] = maxf(float(data.get("best_distance", 0.0)), distance)
	save_profile()

func record_stat(key: String, amount: int = 1, keep_max: bool = false) -> void:
	if not data.has("stats"):
		data["stats"] = {}
	var current := int(data["stats"].get(key, 0))
	data["stats"][key] = maxi(current, amount) if keep_max else current + amount
	save_profile()

func get_setting(key: String, fallback: Variant = null) -> Variant:
	return data.get("settings", {}).get(key, fallback)

func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save_profile()

func owns_skin(skin_id: String) -> bool:
	return skin_id in data.get("unlocks", {}).get("skins_owned", [])

func unlock_skin(skin_id: String) -> void:
	var owned: Array = data["unlocks"]["skins_owned"]
	if skin_id not in owned:
		owned.append(skin_id)
		save_profile()

func equipped_skin() -> String:
	return str(data.get("unlocks", {}).get("skin_equipped", "default"))

func equip_skin(skin_id: String) -> void:
	if owns_skin(skin_id):
		data["unlocks"]["skin_equipped"] = skin_id
		save_profile()

func reset_progress() -> void:
	data = _defaults()
	save_profile()
