shader_type spatial;
render_mode cull_disabled;
// Hero car paint: clearcoat, metallic flake sparkle, sky and dynamic planar
// reflections, dirt weathering and rain gloss.

uniform vec3 lacquer : source_color = vec3(0.79, 0.04, 0.12);
uniform sampler2D scenery : filter_linear_mipmap, repeat_enable;
uniform bool tinted = false;
uniform float daylight = 1.0;
uniform float flake_strength = 0.42;
uniform float flake_scale = 380.0;
uniform float reflection_strength = 1.0;
uniform bool use_planar = false;
uniform sampler2D reflection_tex : filter_linear_mipmap, repeat_disable;
uniform mat4 reflection_matrix = mat4(1.0);
uniform float dirt = 0.0;
uniform float wetness = 0.0;
uniform vec3 sun_dir = vec3(0.35, 0.7, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.8);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// Metallic flakes perturb the surface normal per micro-cell.
	vec3 cell = floor(wp * flake_scale);
	float h1 = hash13(cell);
	float h2 = hash13(cell + 1.7);
	float h3 = hash13(cell + 5.3);
	vec3 frnd = vec3(h1, h2, h3) - 0.5;
	vec3 fwn = normalize(wn + frnd * flake_strength * (tinted ? 0.12 : 1.0));
	vec3 fn = normalize((VIEW_MATRIX * vec4(fwn, 0.0)).xyz);
	NORMAL = fn;

	vec3 r = reflect(-v, n);
	vec2 sphere = vec2(atan(r.x, r.z) * 0.159155 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31831);
	vec3 sky = textureLod(scenery, sphere, 2.0).rgb;
	float env = 0.2 + 0.8 * clamp(daylight, 0.0, 1.2);
	vec3 refl = sky * env;

	if (use_planar) {
		vec3 wv = normalize(CAMERA_POSITION_WORLD - wp);
		vec3 rwf = reflect(-wv, fwn);
		vec3 hit = wp + rwf * 3.5;
		vec4 clip = reflection_matrix * vec4(hit, 1.0);
		if (clip.w > 0.0) {
			vec2 puv = clip.xy / clip.w * 0.5 + 0.5;
			if (puv.x > 0.01 && puv.x < 0.99 && puv.y > 0.01 && puv.y < 0.99) {
				refl = textureLod(reflection_tex, puv, 1.5).rgb * env;
			}
		}
	}

	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
	float gloss = tinted ? 0.92 : 0.66;

	vec3 wv = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 hn = normalize(sun_dir + wv);
	float spec = pow(max(dot(fwn, hn), 0.0), tinted ? 220.0 : 130.0);
	float glint = pow(max(dot(reflect(-sun_dir, fwn), wv), 0.0), 140.0) * h1 * (tinted ? 0.15 : 1.0);

	vec3 base = lacquer * (tinted ? 0.3 : (0.7 + 0.3 * h2));
	float dn = hash13(floor(wp * 1.7) + 3.1);
	float low = 1.0 - smoothstep(0.15, 1.15, wp.y);
	float dirt_mask = clamp(dirt, 0.0, 1.0) * smoothstep(0.22, 0.95, dn * 0.6 + low * 0.8);
	base = mix(base, vec3(0.22, 0.18, 0.13) * (0.55 + 0.5 * dn), dirt_mask * 0.72);

	float wet = clamp(wetness, 0.0, 1.0);
	ALBEDO = base * mix(1.0, 0.86, wet);
	ROUGHNESS = tinted ? 0.05 : mix(mix(0.2, 0.62, dirt_mask), 0.08, wet * 0.7);
	METALLIC = tinted ? 0.88 : mix(0.62, 0.2, dirt_mask);
	SPECULAR = 0.68;

	EMISSION = refl * fres * gloss * reflection_strength
		+ sun_color * (spec * 1.9 + glint * flake_strength * 2.2) * clamp(daylight, 0.0, 1.2) * (tinted ? 0.9 : 1.0);
}
