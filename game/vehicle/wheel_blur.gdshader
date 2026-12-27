shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Wheel-spoke motion blur disc (per-object motion blur proxy for spinning rims).

uniform float blur = 0.0;
uniform vec3 base_color : source_color = vec3(0.42, 0.44, 0.48);
uniform vec3 dark_color : source_color = vec3(0.04, 0.04, 0.05);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float streaks = 0.5 + 0.5 * sin(a * 10.0 + r * 3.0 + 1.3);
	float rim = smoothstep(0.28, 0.36, r) * (1.0 - smoothstep(0.86, 0.98, r));
	float spokes = smoothstep(0.55, 0.85, streaks) * smoothstep(0.3, 0.48, r) * (1.0 - smoothstep(0.72, 0.84, r));
	vec3 c = mix(dark_color, base_color, spokes);
	ALBEDO = c;
	ALPHA = clamp(blur * (0.1 + spokes * 0.55) * rim, 0.0, 0.62);
}
