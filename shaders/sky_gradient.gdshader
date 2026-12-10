shader_type sky;
// SUN BLAZE — stylised sunset sky for the endless runner.
uniform vec3 top_color : source_color = vec3(0.11, 0.13, 0.31);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.52, 0.24);
uniform vec3 sun_color : source_color = vec3(1.0, 0.87, 0.55);
uniform float sun_size : hint_range(0.0, 1.0) = 0.09;
uniform float horizon_softness : hint_range(0.01, 0.6) = 0.18;

void sky() {
	float h = clamp(EYEDIR.y * 0.5 + 0.5, 0.0, 1.0);
	float t = smoothstep(0.5 - horizon_softness, 0.5 + horizon_softness, h);
	vec3 col = mix(horizon_color, top_color, t);
	float sun_dot = dot(EYEDIR, LIGHT0_DIRECTION);
	float disc = smoothstep(1.0 - sun_size, 1.0 - sun_size * 0.55, sun_dot);
	col = mix(col, sun_color, disc * 0.95);
	col += sun_color * pow(max(sun_dot, 0.0), 22.0) * 0.28;
	// subtle banding-free dither to avoid gradient steps on mobile
	col += (fract(sin(dot(EYEDIR, vec3(12.9898, 78.233, 45.164))) * 43758.5453) - 0.5) * 0.006;
	if (EYEDIR.y < 0.0) {
		col = mix(vec3(0.07, 0.06, 0.10), horizon_color * 0.35, smoothstep(-0.35, 0.0, EYEDIR.y));
	}
	COLOR = col;
}
