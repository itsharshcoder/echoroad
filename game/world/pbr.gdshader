shader_type spatial;
render_mode cull_disabled;
// Photoscanned PBR surface: triplanar mapping, steep parallax occlusion,
// vertex tint, weathering, rain wetness, wind sway for cloth and translucency.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform bool use_normal = false;
uniform bool use_pom = false;
uniform bool use_uv = false;
uniform float tile = 0.5;
uniform float pom_depth = 0.035;
uniform float pom_steps = 8.0;
uniform float normal_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float roughness_mul = 1.0;
uniform float metalness = 0.0;
uniform float wetness = 0.0;
uniform float weathering = 0.35;
uniform float dirt_base = 0.3;
uniform vec3 dirt_color : source_color = vec3(0.11, 0.09, 0.07);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float sway = 0.0;
uniform float translucency = 0.0;
uniform float specular = 0.5;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float w = UV.y * UV.y;
		float ph = wp.x * 0.35 + wp.z * 0.27;
		wp.x += (sin(TIME * 2.1 + ph) + 0.5 * sin(TIME * 4.3 + ph * 1.7)) * sway * w;
		wp.y += (cos(TIME * 1.7 + ph) - 0.4) * sway * 0.35 * w;
		wp.z += sin(TIME * 2.6 + ph * 1.3) * sway * 0.5 * w;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float height_at(vec2 uv) {
	return 1.0 - texture(height_tex, uv).r;
}

void fragment() {
	vec3 gn = normalize(wnrm);
	vec3 an = abs(gn);
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 bw = pow(an, vec3(4.0));
	float bwsum = max(bw.x + bw.y + bw.z, 0.0001);
	bw /= bwsum;

	vec2 ux = wpos.zy * tile;
	vec2 uy = wpos.xz * tile;
	vec2 uz = wpos.xy * tile;
	if (use_uv) {
		ux = UV;
		uy = UV;
		uz = UV;
		bw = vec3(1.0, 0.0, 0.0);
	}

	// Steep parallax occlusion along the dominant projection axis.
	vec2 delta = vec2(0.0);
	if (use_pom) {
		vec2 vproj;
		vec2 base;
		if (an.x >= an.y && an.x >= an.z) {
			vproj = -vec2(vdir.z, vdir.y) / max(an.x, 0.3);
			base = ux;
		} else if (an.y >= an.z) {
			vproj = -vec2(vdir.x, vdir.z) / max(an.y, 0.3);
			base = uy;
		} else {
			vproj = -vec2(vdir.x, vdir.y) / max(an.z, 0.3);
			base = uz;
		}
		float layers = max(pom_steps, 1.0);
		vec2 step_uv = vproj * pom_depth / layers;
		float depth = 0.0;
		float cur = 0.0;
		vec2 duv = base;
		float h = height_at(duv);
		for (int i = 0; i < 12; i++) {
			if (float(i) >= layers || cur >= h) {
				break;
			}
			duv -= step_uv;
			h = height_at(duv);
			cur += 1.0 / layers;
		}
		delta = duv - base;
	}

	vec3 alb = texture(albedo_tex, ux + delta).rgb * bw.x + texture(albedo_tex, uy + delta).rgb * bw.y + texture(albedo_tex, uz + delta).rgb * bw.z;
	float rough = texture(rough_tex, ux + delta).r * bw.x + texture(rough_tex, uy + delta).r * bw.y + texture(rough_tex, uz + delta).r * bw.z;
	float ao = texture(ao_tex, ux + delta).r * bw.x + texture(ao_tex, uy + delta).r * bw.y + texture(ao_tex, uz + delta).r * bw.z;
	vec3 wn = gn;
	if (use_normal) {
		vec3 nx = texture(normal_tex, ux + delta).xyz * 2.0 - 1.0;
		vec3 ny = texture(normal_tex, uy + delta).xyz * 2.0 - 1.0;
		vec3 nz = texture(normal_tex, uz + delta).xyz * 2.0 - 1.0;
		wn = normalize(gn
			+ vec3(0.0, nx.y, nx.x) * bw.x * normal_strength
			+ vec3(ny.x, 0.0, ny.y) * bw.y * normal_strength
			+ vec3(nz.x, nz.y, 0.0) * bw.z * normal_strength);
	}

	// Avoid high-frequency normal sparkle where a pixel spans many texels.
	float far_mix = smoothstep(8.,48.,length(CAMERA_POSITION_WORLD - wpos));
	wn = normalize(mix(wn,gn,far_mix*.78));
	vec3 col = alb * tint * COLOR.rgb;
	float r = clamp(rough * roughness_mul, 0.04, 1.0);

	// Weathering: dirt, grime and faded sun-bleached variation.
	float noise = texture(ao_tex, uy * 0.19 + vec2(0.17, 0.41)).r;
	float grime = clamp(weathering, 0.0, 1.0) * (1.0 - smoothstep(0.0, dirt_base + 0.5, wpos.y - 0.2)) * (0.45 + 0.55 * noise);
	float streaks = smoothstep(0.62, 0.9, noise) * clamp(weathering, 0.0, 1.0) * 0.25;
	float dm = clamp(grime + streaks, 0.0, 0.85);
	col = mix(col, dirt_color * (0.55 + col * 1.2), dm * 0.7);
	r = mix(r, 0.94, dm * 0.6);

	// Rain: darken and gloss the surface; low spots collect glossy puddles.
	float wet = clamp(wetness, 0.0, 1.0);
	float puddle = smoothstep(0.52, 0.72, sin(wpos.x * 0.33 + sin(wpos.z * 0.27)) * 0.5 + 0.5 + (noise - 0.5) * 0.5);
	col *= mix(1.0, 0.58, wet);
	r = mix(r, 0.05, wet * (0.5 + 0.5 * puddle));

	ALBEDO = col;
	ROUGHNESS = r;
	METALLIC = metalness;
	SPECULAR = specular;
	AO = clamp(ao * COLOR.a, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	if (emission_energy > 0.0) {
		EMISSION = emission_color * COLOR.rgb * emission_energy;
	}
	if (translucency > 0.0) {
		BACKLIGHT = col * translucency;
	}
}
