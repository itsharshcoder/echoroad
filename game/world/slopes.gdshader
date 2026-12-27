shader_type spatial;
render_mode cull_disabled;
// Terrain: photoscanned rock, grass and sand blended by slope, height and
// noise, with rain wetness and distance haze.

uniform sampler2D rock_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wetness = 0.0;
uniform float snow_line = 165.0;
uniform float brightness = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnrm);
	float grade = 1.0 - abs(n.y);
	vec3 an = abs(n);
	vec3 bw = pow(an, vec3(4.0));
	bw /= max(bw.x + bw.y + bw.z, 0.0001);

	vec2 rx = wpos.zy * 0.11;
	vec2 ry = wpos.xz * 0.11;
	vec2 rz = wpos.xy * 0.11;
	vec3 rock = texture(rock_diff, rx).rgb * bw.x + texture(rock_diff, ry).rgb * bw.y + texture(rock_diff, rz).rgb * bw.z;
	vec3 rn = (texture(rock_nor, rx).xyz * 2.0 - 1.0) * bw.x + (texture(rock_nor, ry).xyz * 2.0 - 1.0) * bw.y + (texture(rock_nor, rz).xyz * 2.0 - 1.0) * bw.z;
	float rr = texture(rock_rough, ry).r;

	vec2 g_uv = wpos.xz * 0.16;
	vec2 m_uv = wpos.xz * 0.021;
	float mask = texture(grass_diff, m_uv).r;
	vec3 grass = texture(grass_diff, g_uv).rgb;
	vec3 gn = texture(grass_nor, g_uv).xyz * 2.0 - 1.0;
	vec3 sand = texture(sand_diff, wpos.xz * 0.2).rgb;

	float slope = smoothstep(0.1, 0.42, grade + 0.5 * (mask - 0.45));
	float beach = 1.0 - smoothstep(0.6, 2.6, wpos.y + 1.3 * (mask - 0.5));
	vec3 scrub = grass * mix(vec3(0.17, 0.34, 0.14), vec3(0.59, 0.72, 0.37), smoothstep(0.25, 0.7, mask)) * 1.15;
	vec3 cliff = rock * vec3(0.67, 0.64, 0.62);
	vec3 low = mix(mix(scrub, cliff, slope), sand * 1.08, beach);

	float alpine = smoothstep(52.0, 120.0, wpos.y + 28.0 * (mask - 0.5));
	float snow = smoothstep(snow_line - 22.0, snow_line + 18.0, wpos.y + 30.0 * (rock.r - 0.38) - grade * 70.0);
	vec3 high = mix(rock * vec3(0.35, 0.4, 0.44), vec3(0.40, 0.48, 0.53), snow);
	vec3 col = mix(low, high, alpine) * brightness * (0.71+mask*.34);

	float wet = clamp(wetness, 0.0, 1.0) * (1.0 - alpine);
	col *= mix(1.0, 0.62, wet);

	vec3 wn = normalize(n + vec3(rn.x, 0.0, rn.z) * 0.55 * slope + vec3(gn.x, 0.0, gn.y) * 0.35 * (1.0 - slope));
	ALBEDO = col;
	SPECULAR = .025;
	ROUGHNESS = mix(mix(0.92, rr, slope), 0.06, wet * 0.75);
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
