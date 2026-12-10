class_name EnvironmentBuilder
extends RefCounted
## Builds the sunset world (sky, sun, fog, tone mapping) in code.
##
## Text-scene sub-resources are fragile to hand-edit and shipped UIDs; doing
## this in script keeps run.tscn tiny, makes the look tweakable in one place,
## and lets the game fall back to a plain sky if the shader is missing.

const SKY_SHADER := "res://shaders/sky_gradient.gdshader"

static func build(parent: Node3D) -> Dictionary:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = _make_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.76, 0.54)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.12
	env.fog_enabled = true
	env.fog_light_color = Color(0.97, 0.65, 0.44)
	env.fog_density = 0.006
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04

	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	parent.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-32, 28, 0)
	sun.light_color = Color(1.0, 0.85, 0.69)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	parent.add_child(sun)

	return {"world": world, "sun": sun}

static func _make_sky() -> Sky:
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	if ResourceLoader.exists(SKY_SHADER):
		var shader: Shader = load(SKY_SHADER)
		if shader != null:
			var mat := ShaderMaterial.new()
			mat.shader = shader
			set_shader_color(mat, "top_color", Color(0.11, 0.13, 0.31))
			set_shader_color(mat, "horizon_color", Color(1.0, 0.52, 0.24))
			set_shader_color(mat, "sun_color", Color(1.0, 0.87, 0.55))
			mat.set_shader_parameter("sun_size", 0.09)
			mat.set_shader_parameter("horizon_softness", 0.18)
			sky.sky_material = mat
			return sky
	# Fallback: a warm procedural sky, no shader required.
	var proc := ProceduralSkyMaterial.new()
	proc.sky_top_color = Color(0.11, 0.13, 0.31)
	proc.sky_horizon_color = Color(1.0, 0.52, 0.24)
	proc.ground_horizon_color = Color(0.55, 0.3, 0.22)
	proc.ground_bottom_color = Color(0.07, 0.06, 0.1)
	sky.sky_material = proc
	return sky

## Godot shades uniform hint names verbatim; accept either spelling so a
## rename in the shader file cannot silently drop the palette.
static func set_shader_color(mat: ShaderMaterial, base: String, value: Color) -> void:
	mat.set_shader_parameter(base, value)
	mat.set_shader_parameter(base.replace("color", "colour"), value)
