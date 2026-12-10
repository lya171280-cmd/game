extends Node
## Supabase-backed leaderboard (REST API).
## Config read from res://config/supabase.json: {"url": "https://xxx.supabase.co", "anon_key": "..."}

var cfg: Dictionary = {}
var enabled := false


func _ready() -> void:
	var f := FileAccess.open("res://config/supabase.json", FileAccess.READ)
	if f != null:
		var data = JSON.parse_string(f.get_as_text())
		if typeof(data) == TYPE_DICTIONARY and data.has("url") and data.has("anon_key"):
			cfg = data
			enabled = true
	print("[Leaderboard] enabled=", enabled)


func _headers() -> PackedStringArray:
	return PackedStringArray([
		"apikey: %s" % cfg.get("anon_key", ""),
		"Authorization: Bearer %s" % cfg.get("anon_key", ""),
		"Content-Type: application/json",
	])


func submit_score(player_name: String, score: int) -> void:
	if not enabled:
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		print("[Leaderboard] submit status=", code)
		http.queue_free()
	)
	var body := JSON.stringify({"player_name": player_name, "score": score})
	var err := http.request("%s/rest/v1/leaderboard" % cfg.get("url", ""), _headers(), HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()


func fetch_top(hud: Node, limit: int = 10) -> void:
	if not enabled:
		if hud != null and hud.has_method("set_leaderboard_error"):
			hud.set_leaderboard_error("Offline — configure config/supabase.json")
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if code == 200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			if typeof(data) == TYPE_ARRAY and hud != null and hud.has_method("show_leaderboard_rows"):
				hud.show_leaderboard_rows(data)
			elif hud != null and hud.has_method("set_leaderboard_error"):
				hud.set_leaderboard_error("Unexpected response")
		elif hud != null and hud.has_method("set_leaderboard_error"):
			hud.set_leaderboard_error("Server error (%d)" % code)
		http.queue_free()
	)
	var url := "%s/rest/v1/leaderboard?select=player_name,score&order=score.desc&limit=%d" % [cfg.get("url", ""), limit]
	var err := http.request(url, _headers())
	if err != OK:
		if hud != null and hud.has_method("set_leaderboard_error"):
			hud.set_leaderboard_error("Request failed")
		http.queue_free()
