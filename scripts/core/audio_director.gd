extends Node
## AudioDirector — one place for music, SFX and haptics.
##
## Preloads every Kenney SFX clip, exposes named one-shots with light
## polyphony, and drives mobile haptics through Input.vibrate_handheld().
## Respects the player's settings toggles.

const SFX_DIR := "res://assets/audio/"
const SFX_FILES := {
	"jump": "jump.ogg",
	"land": "land.ogg",
	"coin": "coin.ogg",
	"fail": "fall.ogg",
	"break": "break.ogg",
	"step": "walking.ogg",
}
const SFX_GAIN := {
	"jump": -6.0,
	"land": -8.0,
	"coin": -4.0,
	"fail": -3.0,
	"break": -5.0,
	"step": -14.0,
}
const POOL_SIZE := 8

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index := 0
var _music_player: AudioStreamPlayer
var _sfx_enabled: bool = true
var _haptics_enabled: bool = true
var _last_step_ms: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_FILES:
		var path: String = SFX_DIR + SFX_FILES[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)
	apply_settings()

func apply_settings() -> void:
	_sfx_enabled = bool(SaveGame.get_setting("sfx", true))
	_haptics_enabled = bool(SaveGame.get_setting("haptics", true))
	if not _sfx_enabled and _music_player.playing:
		_music_player.stop()

func play_sfx(name: String, pitch_variation: float = 0.08) -> void:
	if not _sfx_enabled or not _streams.has(name):
		return
	var p := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	p.stream = _streams[name]
	p.volume_db = float(SFX_GAIN.get(name, -6.0))
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()

func footstep() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_step_ms < 260:
		return
	_last_step_ms = now
	play_sfx("step", 0.12)

func play_music(stream: AudioStream, fade_in: bool = true) -> void:
	if not bool(SaveGame.get_setting("music", true)) or stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.volume_db = -18.0 if fade_in else 0.0
	_music_player.play()
	if fade_in:
		var tw := create_tween()
		tw.tween_property(_music_player, "volume_db", -6.0, 1.2)

func stop_music(fade: bool = true) -> void:
	if not _music_player.playing:
		return
	if not fade:
		_music_player.stop()
		return
	var tw := create_tween()
	tw.tween_property(_music_player, "volume_db", -40.0, 0.5)
	tw.tween_callback(_music_player.stop)

func haptic(duration_ms: int = 35, amplitude: float = 0.6) -> void:
	if not _haptics_enabled:
		return
	Input.vibrate_handheld(duration_ms, amplitude)
