class_name EnvironmentBuilder
extends RefCounted
## Builds and live-updates the sunset world (sky, sun, fog, tone mapping).
##
## Kept in code rather than the .tscn so the palette can change with the
## chapter (see ChapterTheme) without touching scene files, and so the game
## degrades to a procedural sky if the shader is ever missing.

const ChapterTheme = preload("res://scripts/core/chapter_theme.gd")
const SKY_SHADER := "res://shaders/sky_gradient.gdshader"

static var _mat: ShaderMaterial
static var _proc: ProceduralSkyMaterial
static var _env: Environment
static var _sun: DirectionalLight3D

static func build(parent: Node3D) -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.12
	_env.fog_enabled = true
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.12
	_env.adjustment_contrast = 1.04

	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	if ResourceLoader.exists(SKY_SHADER):
		var shader: Shader = load(SKY_SHADER)
		if shader != null:
			_mat = ShaderMaterial.new()
			_mat.shader = shader
	else:
		_proc = ProceduralSkyMaterial.new()
		sky.sky_material = _proc
	_env.sky = sky
	sky.sky_material = _mat if _mat != null else _proc
	if _mat != null:
		sky.sky_material = _mat

	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = _env
	parent.add_child(world)

	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-32, 28, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	parent.add_child(_sun)

	apply_theme(ChapterTheme.get_theme(0))

static func apply_theme(theme: Dictionary) -> void:
	if _env == null:
		return
	_env.ambient_light_color = theme["ambient"]
	_env.ambient_light_energy = 0.85
	_env.fog_light_color = theme["fog"]
	_env.fog_density = float(theme["fog_density"])
	if _sun != null:
		_sun.light_color = theme["sun"]
		_sun.light_energy = 1.15
	if _mat != null:
		_mat.set_shader_parameter("top_color", theme["top"])
		_mat.set_shader_parameter("horizon_color", theme["horizon"])
		_mat.set_shader_parameter("sun_color", theme["sun"])
		_mat.set_shader_parameter("sun_size", 0.09)
		_mat.set_shader_parameter("horizon_softness", 0.18)
	elif _proc != null:
		_proc.sky_top_color = theme["top"]
		_proc.sky_horizon_color = theme["horizon"]
		_proc.ground_horizon_color = (theme["fog"] as Color).darkened(0.35)
		_proc.ground_bottom_color = Color(0.05, 0.05, 0.09)
