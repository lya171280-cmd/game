extends CanvasLayer
## HUD: menu, in-game score bar, game over screen, leaderboard view.

signal start_pressed
signal restart_pressed
signal menu_pressed
signal name_changed(new_name: String)

var root: Control
var menu_panel: PanelContainer
var gameover_panel: PanelContainer
var leaderboard_panel: PanelContainer
var hud_bar: Control

var score_label: Label
var coins_label: Label
var best_hud_label: Label

var menu_best_label: Label
var name_edit: LineEdit

var go_score_label: Label
var go_best_label: Label
var go_new_best: Label

var lb_list: VBoxContainer
var lb_status: Label
var lb_from_gameover := false


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_hud_bar()
	_build_menu()
	_build_gameover()
	_build_leaderboard()


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.12, 0.24, 0.92)
	sb.corner_radius_top_left = 22
	sb.corner_radius_top_right = 22
	sb.corner_radius_bottom_left = 22
	sb.corner_radius_bottom_right = 22
	sb.content_margin_left = 38.0
	sb.content_margin_right = 38.0
	sb.content_margin_top = 30.0
	sb.content_margin_bottom = 30.0
	sb.border_width_bottom = 3
	sb.border_width_top = 3
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_color = Color(1.0, 0.85, 0.3, 0.9)
	return sb


func _make_button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 74)
	b.add_theme_font_size_override("font_size", font_size)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.72, 0.18)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(1.0, 0.82, 0.32)
	b.add_theme_stylebox_override("hover", sbh)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(0.88, 0.6, 0.12)
	b.add_theme_stylebox_override("pressed", sbp)
	return b


func _make_label(text: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _center_panel(panel: PanelContainer) -> void:
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.mouse_filter = Control.MOUSE_FILTER_STOP


# ------------------------------------------------------------------ HUD bar

func _build_hud_bar() -> void:
	hud_bar = Control.new()
	hud_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_bar)

	score_label = _make_label("SCORE 0", 44, Color.WHITE)
	score_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	score_label.position = Vector2(36, 18)
	score_label.size = Vector2(420, 60)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_bar.add_child(score_label)

	coins_label = _make_label("COINS 0", 44, Color(1.0, 0.85, 0.25))
	coins_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	coins_label.position = Vector2(-160, 18)
	coins_label.size = Vector2(320, 60)
	hud_bar.add_child(coins_label)

	best_hud_label = _make_label("BEST 0", 40, Color(0.75, 0.85, 1.0))
	best_hud_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	best_hud_label.position = Vector2(-456, 22)
	best_hud_label.size = Vector2(420, 60)
	best_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_bar.add_child(best_hud_label)


# ------------------------------------------------------------------ menu

func _build_menu() -> void:
	menu_panel = PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", _panel_style())
	_center_panel(menu_panel)
	root.add_child(menu_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_panel.add_child(v)

	var title := _make_label("SKYDASH RUNNER", 72, Color(1.0, 0.9, 0.35))
	v.add_child(title)
	var sub := _make_label("Endless Runner • Godot 4 • Kenney Assets", 26, Color(0.8, 0.88, 1.0))
	v.add_child(sub)

	menu_best_label = _make_label("BEST SCORE: 0", 38, Color.WHITE)
	v.add_child(menu_best_label)

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Player name"
	name_edit.text = "Player"
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(320, 60)
	name_edit.add_theme_font_size_override("font_size", 30)
	name_edit.text_changed.connect(func(t: String) -> void: name_changed.emit(t))
	v.add_child(name_edit)

	var play_btn := _make_button("▶  PLAY", 40)
	play_btn.pressed.connect(func() -> void: start_pressed.emit())
	v.add_child(play_btn)

	var lb_btn := _make_button("🏆  LEADERBOARD", 32)
	lb_btn.pressed.connect(_show_leaderboard)
	v.add_child(lb_btn)


# ------------------------------------------------------------------ gameover

func _build_gameover() -> void:
	gameover_panel = PanelContainer.new()
	gameover_panel.add_theme_stylebox_override("panel", _panel_style())
	_center_panel(gameover_panel)
	root.add_child(gameover_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	gameover_panel.add_child(v)

	v.add_child(_make_label("GAME OVER", 64, Color(1.0, 0.42, 0.4)))
	go_score_label = _make_label("SCORE: 0", 46, Color.WHITE)
	v.add_child(go_score_label)
	go_best_label = _make_label("BEST: 0", 34, Color(0.75, 0.85, 1.0))
	v.add_child(go_best_label)
	go_new_best = _make_label("★ NEW BEST! ★", 40, Color(1.0, 0.85, 0.25))
	v.add_child(go_new_best)

	var retry := _makebutton_retry()
	v.add_child(retry)
	var menu := _make_button("MENU", 32)
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	v.add_child(menu)


func _makebutton_retry() -> Button:
	var b := _make_button("↻  RETRY", 40)
	b.pressed.connect(func() -> void: restart_pressed.emit())
	return b


# ------------------------------------------------------------------ leaderboard

func _build_leaderboard() -> void:
	leaderboard_panel = PanelContainer.new()
	leaderboard_panel.add_theme_stylebox_override("panel", _panel_style())
	_center_panel(leaderboard_panel)
	root.add_child(leaderboard_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(560, 420)
	leaderboard_panel.add_child(v)

	v.add_child(_make_label("🏆 LEADERBOARD", 48, Color(1.0, 0.9, 0.35)))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 300)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	lb_list = VBoxContainer.new()
	lb_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_list.add_theme_constant_override("separation", 6)
	scroll.add_child(lb_list)

	lb_status = _make_label("Loading...", 24, Color(0.7, 0.8, 1.0))
	v.add_child(lb_status)

	var back := _make_button("BACK", 30)
	back.pressed.connect(_hide_leaderboard)
	v.add_child(back)


func _show_leaderboard() -> void:
	lb_from_gameover = gameover_panel.visible
	menu_panel.visible = false
	gameover_panel.visible = false
	leaderboard_panel.visible = true
	lb_status.text = "Loading..."
	var main := get_parent()
	if main.has_method("request_leaderboard"):
		main.request_leaderboard(self)


func _hide_leaderboard() -> void:
	leaderboard_panel.visible = false
	if lb_from_gameover:
		gameover_panel.visible = true
	else:
		menu_panel.visible = true


func show_leaderboard_rows(rows: Array) -> void:
	for child in lb_list.get_children():
		child.queue_free()
	if rows.is_empty():
		lb_list.add_child(_make_label("No scores yet — be the first!", 26, Color(0.8, 0.88, 1.0)))
	else:
		for i in range(rows.size()):
			var row = rows[i]
			var pname := str(row.get("player_name", row.get("player", "???")))
			var pscore := int(row.get("score", 0))
			var medal: Array = ["🥇", "🥈", "🥉"]
			var prefix: String = str(medal[i]) if i < 3 else ("%2d." % (i + 1))
			lb_list.add_child(_make_label("%s  %s   —   %d" % [prefix, pname, pscore], 28, Color.WHITE))
	lb_status.text = "Powered by Supabase"


func set_leaderboard_error(msg: String) -> void:
	lb_status.text = msg


# ------------------------------------------------------------------ api

func show_menu(best: int) -> void:
	menu_panel.visible = true
	gameover_panel.visible = false
	leaderboard_panel.visible = false
	hud_bar.visible = false
	menu_best_label.text = "BEST SCORE: %d" % best


func show_hud() -> void:
	menu_panel.visible = false
	gameover_panel.visible = false
	leaderboard_panel.visible = false
	hud_bar.visible = true


func show_gameover(score: int, best: int, is_new_best: bool) -> void:
	menu_panel.visible = false
	leaderboard_panel.visible = false
	hud_bar.visible = false
	gameover_panel.visible = true
	go_score_label.text = "SCORE: %d" % score
	go_best_label.text = "BEST: %d" % best
	go_new_best.visible = is_new_best


func update_score(score: int, coins: int, best: int) -> void:
	score_label.text = "SCORE %d" % score
	coins_label.text = "COINS %d" % coins
	best_hud_label.text = "BEST %d" % best


func set_player_name(pname: String) -> void:
	name_edit.text = pname
