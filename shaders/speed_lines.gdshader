shader_type canvas_item;
// Radial speed streaks drawn over the screen when the run speeds up.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 streak_color : source_color = vec4(1.0, 0.93, 0.72, 1.0);

float hash(float n) { return fract(sin(n) * 43758.5453123); }

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float r = length(uv);
	float a = atan(uv.y, uv.x);
	float spokes = 46.0;
	float id = floor((a / 6.2831853 + 0.5) * spokes);
	float line = smoothstep(0.86, 1.0, fract((a / 6.2831853 + 0.5) * spokes));
	float phase = fract(hash(id) + TIME * (0.55 + hash(id + 3.1) * 0.9));
	float band = smoothstep(0.15, 0.55, r) * (1.0 - smoothstep(0.55, 0.95, r));
	float streak = line * smoothstep(0.35, 0.95, phase) * band;
	COLOR = vec4(streak_color.rgb, streak * intensity * 0.55);
}
