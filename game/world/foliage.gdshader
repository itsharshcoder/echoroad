shader_type spatial;
render_mode cull_disabled;
// Foliage cards: procedurally shaped leaves, wind sway and flutter,
// back-lit translucency and root ambient occlusion.

uniform vec3 leaf_tint : source_color = vec3(0.46, 0.68, 0.2);
uniform float translucency = 0.8;
uniform float sway = 0.35;
uniform float wind_time = 1.0;
uniform float leaf_shape = 1.0;
uniform float roughness = 0.6;
uniform float flutter = 0.12;
uniform float alpha_cut = 0.5;

varying float ao_v;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = root.x * 0.21 + root.z * 0.17;
	float w = UV.y;
	float gust = sin(TIME * 1.3 * wind_time + ph) * 0.55 + sin(TIME * 2.9 * wind_time + ph * 1.7) * 0.28 + 0.42;
	vec3 off = vec3(gust, sin(TIME * 2.2 * wind_time + ph + UV.x * 3.0) * 0.22, cos(TIME * 1.1 * wind_time + ph) * 0.6) * sway * w * w;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	ao_v = mix(0.42, 1.0, w);
}

void fragment() {
	float mask = 1.0;
	vec2 p = UV * 2.0 - 1.0;
	if (leaf_shape > 2.5) {
		float blade = (1.0 - UV.y) * 0.9 + 0.08;
		mask = step(abs(p.x), blade);
	} else if (leaf_shape > 1.5) {
		float along = UV.y;
		float across = abs(p.x);
		float taper = 1.0 - smoothstep(0.1, 1.0, along) * 0.8;
		float serr = 0.5 + 0.5 * sin(along * 42.0 + 0.6);
		mask = step(across, taper * (0.35 + 0.65 * serr));
		mask *= smoothstep(0.0, 0.05, along);
	} else if (leaf_shape > 0.5) {
		float d = length(vec2(p.x * 1.2, p.y + 0.22 * p.x * p.x));
		mask = smoothstep(1.0, 0.7, d);
	}
	ALPHA = mask;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	vec3 col = COLOR.rgb * leaf_tint * vec3(.42,.46,.36);
	col *= mix(0.82, 1.14, smoothstep(-0.6, 0.8, p.y));
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = 0.22;
	BACKLIGHT = col * translucency * .61;
	AO = ao_v * COLOR.a;
	vec3 n = normalize(vec3(sin(UV.x * 8.0 + TIME * 3.1 + UV.y * 3.0), 0.4, cos(UV.y * 6.0 + TIME * 2.4)) * flutter);
	NORMAL = normalize(NORMAL + n*.18);
}
