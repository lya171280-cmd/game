extends Node2D
## SkyDash Runner - main game manager.
## Builds the whole scene from code and uses Kenney CC0 art loaded from res://assets/.

const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")
const LeaderboardScript := preload("res://scripts/leaderboard.gd")

enum State { MENU, PLAYING, GAMEOVER }

const VIEW_W := 1280.0
const VIEW_H := 720.0
const GROUND_TOP := 560.0
const PLAYER_X := 300.0

var state: int = State.MENU
var speed := 380.0
var distance := 0.0
var coins := 0
var score := 0
var best := 0
var player_name := "Player"
var run_time := 0.0

var world: Node2D
var bg_layer: Node2D
var player: CharacterBody2D
var hud: CanvasLayer
var leaderboard: Node
var music_player: AudioStreamPlayer
var sfx_players: Dictionary = {}

var ground_tiles: Array = []
var ground_bodies: Array = []
var clouds: Array = []
var hills: Array = []
var obstacles: Array = []
var coin_nodes: Array = []

var spawn_accum := 900.0
var rng := RandomNumberGenerator.new()
var tex: Dictionary = {}
var scroll_t := 0.0


func _ready() -> void:
	rng.randomize()
	_load_assets()
	_build_background()
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	_build_ground()
	_spawn_player()
	_build_audio()
	leaderboard = LeaderboardScript.new()
	leaderboard.name = "Leaderboard"
	add_child(leaderboard)
	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.start_pressed.connect(_on_start_pressed)
	hud.restart_pressed.connect(_on_start_pressed)
	hud.menu_pressed.connect(_on_menu_pressed)
	hud.name_changed.connect(_on_name_changed)
	best = _load_best()
	hud.show_menu(best)
	hud.set_player_name(player_name)


# ---------------------------------------------------------------- assets

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	return null


func _load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is AudioStream:
			return res
	return null


func _load_assets() -> void:
	tex["walk1"] = _load_tex("res://assets/player/player_walk1.png")
	tex["walk2"] = _load_tex("res://assets/player/player_walk2.png")
	tex["walk3"] = _load_tex("res://assets/player/player_walk3.png")
	tex["jump"] = _load_tex("res://assets/player/player_jump.png")
	tex["ground"] = _load_tex("res://assets/world/ground.png")
	tex["crate"] = _load_tex("res://assets/world/crate.png")
	tex["spikes"] = _load_tex("res://assets/world/spikes.png")
	tex["bird"] = _load_tex("res://assets/world/bird.png")
	tex["coin"] = _load_tex("res://assets/world/coin.png")
	tex["cloud1"] = _load_tex("res://assets/background/cloud1.png")
	tex["cloud2"] = _load_tex("res://assets/background/cloud2.png")
	tex["hills"] = _load_tex("res://assets/background/hills.png")


# ---------------------------------------------------------------- background

func _build_background() -> void:
	bg_layer = Node2D.new()
	bg_layer.name = "Background"
	add_child(bg_layer)

	for i in 2:
		var h := Sprite2D.new()
		if tex["hills"] != null:
			h.texture = tex["hills"]
			var s := 1400.0 / float(tex["hills"].get_height())
			h.scale = Vector2.ONE * (s * 1.1)
		else:
			h.texture = _make_rect_texture(Color(0.35, 0.62, 0.45), 1400, 260)
		h.position = Vector2(i * 1400.0, GROUND_TOP - 40.0)
		h.modulate = Color(0.92, 0.98, 0.92)
		bg_layer.add_child(h)
		hills.append(h)

	for i in 6:
		var c := Sprite2D.new()
		var ct: Texture2D = tex["cloud1"] if (i % 2 == 0 and tex["cloud1"] != null) else tex["cloud2"]
		if ct != null:
			c.texture = ct
			c.scale = Vector2.ONE * rng.randf_range(0.6, 1.1)
		else:
			c.texture = _make_rect_texture(Color(1, 1, 1, 0.85), 220, 90)
		c.position = Vector2(rng.randf_range(0.0, VIEW_W * 2.0), rng.randf_range(60.0, 320.0))
		bg_layer.add_child(c)
		clouds.append(c)


func _make_rect_texture(color: Color, w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- ground

func _build_ground() -> void:
	var tile_w := 128.0
	var count := int(VIEW_W / tile_w) + 3
	for i in count:
		var s := Sprite2D.new()
		if tex["ground"] != null:
			s.texture = tex["ground"]
			s.scale = Vector2.ONE * (tile_w / float(tex["ground"].get_width()))
		else:
			s.texture = _make_rect_texture(Color(0.45, 0.72, 0.32), 128, 128)
		s.position = Vector2(i * tile_w, GROUND_TOP + 64.0)
		world.add_child(s)
		ground_tiles.append(s)

		var body := StaticBody2D.new()
		body.add_to_group("ground")
		body.position = Vector2(s.position.x, GROUND_TOP + 64.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(tile_w, 128.0)
		shape.shape = rect
		body.add_child(shape)
		world.add_child(body)
		ground_bodies.append(body)


func _scroll_ground(delta: float) -> void:
	var tile_w := 128.0
	var span := tile_w * float(ground_tiles.size())
	for i in range(ground_tiles.size()):
		var s: Sprite2D = ground_tiles[i]
		s.position.x -= speed * delta
		if s.position.x < -tile_w:
			s.position.x += span
		var b: StaticBody2D = ground_bodies[i]
		b.position.x = s.position.x


# ---------------------------------------------------------------- player

func _spawn_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.position = Vector2(PLAYER_X, GROUND_TOP - 12.0)
	world.add_child(player)
	var frames: Array[Texture2D] = []
	for k in ["walk1", "walk2", "walk3", "walk2"]:
		if tex[k] != null:
			frames.append(tex[k])
	var jump_tex: Texture2D = tex["jump"]
	if jump_tex == null and frames.size() > 0:
		jump_tex = frames[0]
	player.setup(self, frames, jump_tex)
	player.died.connect(_on_player_died)


# ---------------------------------------------------------------- audio

func _build_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	music_player.volume_db = -8.0
	add_child(music_player)
	var music = _load_audio("res://assets/audio/music_loop.ogg")
	if music == null:
		music = _load_audio("res://assets/audio/music_loop.mp3")
	if music != null:
		if music is AudioStreamOggVorbis:
			music.loop = true
		elif music is AudioStreamMP3:
			music.loop = true
		music_player.stream = music

	for key in ["jump", "jump2", "coin", "hit"]:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_" + key
		p.volume_db = -4.0
		add_child(p)
		sfx_players[key] = p


func play_sfx(key: String) -> void:
	if not sfx_players.has(key):
		return
	var p: AudioStreamPlayer = sfx_players[key]
	var stream = _load_audio("res://assets/audio/sfx_%s.ogg" % key)
	if stream == null:
		stream = _load_audio("res://assets/audio/sfx_%s.wav" % key)
	if stream == null:
		return
	p.stream = stream
	p.play()


func _play_music() -> void:
	if music_player.stream != null and not music_player.playing:
		music_player.play()


# ---------------------------------------------------------------- gameplay

func _on_start_pressed() -> void:
	state = State.PLAYING
	distance = 0.0
	coins = 0
	score = 0
	run_time = 0.0
	speed = 380.0
	spawn_accum = 700.0

	for o in obstacles:
		if is_instance_valid(o):
			o.queue_free()
	obstacles.clear()
	for c in coin_nodes:
		if is_instance_valid(c):
			c.queue_free()
	coin_nodes.clear()

	world.remove_child(player)
	player.free()
	_spawn_player()

	hud.show_hud()
	hud.update_score(0, 0, best)
	_play_music()


func request_leaderboard(hud_ref: Node) -> void:
	if leaderboard != null:
		leaderboard.fetch_top(hud_ref)


func _on_menu_pressed() -> void:
	state = State.MENU
	hud.show_menu(best)


func _on_name_changed(new_name: String) -> void:
	player_name = new_name.strip_edges()
	if player_name.is_empty():
		player_name = "Player"


func _on_player_died() -> void:
	if state != State.PLAYING:
		return
	state = State.GAMEOVER
	score = int(distance / 10.0) + coins * 10
	var is_best := score > best
	if is_best:
		best = score
		_save_best(best)
	hud.show_gameover(score, best, is_best)
	if leaderboard != null:
		leaderboard.submit_score(player_name, score)


func _process(delta: float) -> void:
	scroll_t += delta
	var bg_speed := speed if state == State.PLAYING else 160.0

	for h in hills:
		h.position.x -= bg_speed * 0.25 * delta
		if h.position.x < -1400.0:
			h.position.x += 2800.0
	for c in clouds:
		c.position.x -= bg_speed * 0.12 * delta
		if c.position.x < -260.0:
			c.position.x = VIEW_W + rng.randf_range(40.0, 300.0)
			c.position.y = rng.randf_range(60.0, 320.0)

	if state != State.PLAYING:
		return

	run_time += delta
	distance += speed * delta
	speed = minf(380.0 + run_time * 14.0, 980.0)
	score = int(distance / 10.0) + coins * 10
	hud.update_score(score, coins, best)

	_scroll_ground(delta)

	for o in obstacles:
		if is_instance_valid(o):
			o.position.x -= speed * delta
			if o.is_in_group("bird"):
				o.position.y += sin(scroll_t * 3.0) * 0.6
	for cnode in coin_nodes:
		if is_instance_valid(cnode):
			cnode.position.x -= speed * delta
			var spr = cnode.get_child(0)
			if spr is Sprite2D and spr.texture != null:
				spr.scale.x = absf(cos(scroll_t * 6.0 + cnode.position.y * 0.01)) * 0.55 + 0.25

	for i in range(obstacles.size() - 1, -1, -1):
		if not is_instance_valid(obstacles[i]) or obstacles[i].position.x < -300.0:
			obstacles.remove_at(i)
	for i in range(coin_nodes.size() - 1, -1, -1):
		if not is_instance_valid(coin_nodes[i]) or coin_nodes[i].position.x < -300.0:
			coin_nodes.remove_at(i)

	spawn_accum -= speed * delta
	if spawn_accum <= 0.0:
		_spawn_pattern()
		spawn_accum = rng.randf_range(430.0, 680.0) + speed * 0.25


# ---------------------------------------------------------------- spawning

func _spawn_pattern() -> void:
	var x := VIEW_W + 180.0
	var roll := rng.randf_range(0.0, 1.0)

	if roll < 0.30:
		_spawn_obstacle("crate", Vector2(x, GROUND_TOP - 32.0), Vector2(64.0, 64.0))
		_spawn_coin_arc(x - 30.0, GROUND_TOP - 160.0, 4, 52.0)
	elif roll < 0.55:
		_spawn_obstacle("spikes", Vector2(x, GROUND_TOP - 18.0), Vector2(84.0, 36.0))
		_spawn_coin_arc(x - 20.0, GROUND_TOP - 170.0, 5, 52.0)
	elif roll < 0.75:
		_spawn_obstacle("crate", Vector2(x, GROUND_TOP - 32.0), Vector2(64.0, 64.0))
		_spawn_obstacle("crate", Vector2(x, GROUND_TOP - 92.0), Vector2(64.0, 64.0))
		_spawn_coin_arc(x - 40.0, GROUND_TOP - 220.0, 4, 52.0)
	elif roll < 0.90:
		var bird := StaticBody2D.new()
		bird = _spawn_obstacle("bird", Vector2(x, GROUND_TOP - rng.randf_range(120.0, 190.0)), Vector2(70.0, 46.0))
		bird.add_to_group("bird")
		_spawn_coin_arc(x - 30.0, GROUND_TOP - 80.0, 4, 52.0)
	else:
		_spawn_obstacle("spikes", Vector2(x, GROUND_TOP - 18.0), Vector2(84.0, 36.0))
		_spawn_obstacle("spikes", Vector2(x + 120.0, GROUND_TOP - 18.0), Vector2(84.0, 36.0))
		_spawn_coin_arc(x + 20.0, GROUND_TOP - 190.0, 6, 52.0)


func _spawn_obstacle(kind: String, pos: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.add_to_group("obstacle")
	body.position = pos

	var spr := Sprite2D.new()
	var t: Texture2D = null
	match kind:
		"crate":
			t = tex["crate"]
		"spikes":
			t = tex["spikes"]
		"bird":
			t = tex["bird"]
	if t != null:
		spr.texture = t
		spr.scale = Vector2.ONE * (size.y / float(t.get_height()))
	else:
		spr.texture = _make_rect_texture(Color(0.75, 0.25, 0.2), int(size.x), int(size.y))
	body.add_child(spr)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)

	world.add_child(body)
	obstacles.append(body)
	return body


func _spawn_coin_arc(x: float, y: float, count: int, spacing: float) -> void:
	for i in count:
		var c := Area2D.new()
		var t := float(i) / float(maxi(count - 1, 1))
		c.position = Vector2(x + i * spacing, y - sin(t * PI) * 60.0)
		var spr := Sprite2D.new()
		if tex["coin"] != null:
			spr.texture = tex["coin"]
			spr.scale = Vector2.ONE * (44.0 / float(tex["coin"].get_height()))
		else:
			spr.texture = _make_rect_texture(Color(1.0, 0.85, 0.2), 36, 36)
		c.add_child(spr)
		var shape := CollisionShape2D.new()
		var cir := CircleShape2D.new()
		cir.radius = 26.0
		shape.shape = cir
		c.add_child(shape)
		c.body_entered.connect(_on_coin_body_entered.bind(c))
		world.add_child(c)
		coin_nodes.append(c)


func _on_coin_body_entered(body: Node2D, coin: Area2D) -> void:
	if body != player or state != State.PLAYING:
		return
	if not is_instance_valid(coin) or coin.has_meta("taken"):
		return
	coin.set_meta("taken", true)
	coins += 1
	play_sfx("coin")
	coin.queue_free()


# ---------------------------------------------------------------- save

func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load("user://skydash_save.cfg") == OK:
		return int(cfg.get_value("scores", "best", 0))
	return 0


func _save_best(value: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "best", value)
	cfg.save("user://skydash_save.cfg")


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventScreenTouch and event.pressed:
		tapped = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		tapped = true

	if not tapped:
		return

	match state:
		State.PLAYING:
			player.jump()
		State.MENU:
			_on_start_pressed()
		State.GAMEOVER:
			pass
