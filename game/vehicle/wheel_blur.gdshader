shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Wheel-spoke motion blur disc (per-object motion blur proxy for spinning rims).

uniform float blur = 0.0;
uniform vec3 base_color : source_color = vec3(0.66, 0.68, 0.72);
uniform vec3 dark_color : source_color = vec3(0.05, 0.05, 0.06);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float streaks = 0.5 + 0.5 * sin(a * 12.0 + r * 4.0 + 1.3);
	float rim = smoothstep(0.24, 0.32, r) * (1.0 - smoothstep(0.84, 0.97, r));
	float spokes = smoothstep(0.32, 0.68, streaks) * smoothstep(0.28, 0.46, r) * (1.0 - smoothstep(0.7, 0.8, r));
	vec3 c = mix(dark_color, base_color, spokes);
	ALBEDO = c;
	ALPHA = clamp(blur * rim * 0.8, 0.0, 0.88);
}
