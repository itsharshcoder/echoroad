shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
// Coastal water: vertex swell, animated ripples, rain rings, interactive
// ripple pulses, screen refraction, depth colour, shore foam, caustics and
// sky reflection.

uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform float brightness = 1.0;
uniform float rain = 0.0;
uniform sampler2D bank_image : filter_linear, repeat_disable;
uniform mat4 bank_projection;
uniform bool reflect_banks=false;
uniform float swell = 1.0;
uniform vec3 deep_color : source_color = vec3(0.012, 0.17, 0.24);
uniform vec3 shallow_color : source_color = vec3(0.05, 0.56, 0.55);
uniform vec3 foam_color : source_color = vec3(0.94, 0.98, 0.98);
uniform vec3 sun_dir = vec3(0.35, 0.6, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform vec4 ripples[8];
uniform float clock = 0.0;
uniform float flow = 0.0;
uniform vec2 flow_dir = vec2(0.0, -1.0);

varying vec3 wpos;
varying float wave_h;

float wave(vec2 p, float t, float dist) {
	float near = 1.0 - smoothstep(40.0, 220.0, dist);
	float h = sin(p.x * 0.075 + t * 0.85) * 0.28;
	h += sin(p.y * 0.098 + p.x * 0.03 + t * 1.1) * 0.2;
	h += sin((p.x + p.y) * 0.21 + t * 1.9) * 0.1 * near;
	h += sin((p.x - p.y * 0.6) * 0.47 + t * 2.6) * 0.05 * (1.0 - smoothstep(14.0, 70.0, dist));
	h *= 1.0 - flow * 0.8;
	if (flow > 0.001) {
		vec2 fp = p - flow_dir * t * 2.4;
		h += sin(fp.y * 1.7 + fp.x * 0.5 + t * 2.1) * 0.045;
		h += sin(fp.x * 2.9 - fp.y * 0.7 + t * 3.3) * 0.03;
		h += sin((fp.x + fp.y) * 5.3 + t * 4.6) * 0.018;
	}
	return h;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = distance(wp, INV_VIEW_MATRIX[3].xyz);
	float h = wave(wp.xz, TIME, dist) * swell * (1.0 - smoothstep(150.0, 260.0, dist));
	for (int i = 0; i < 8; i++) {
		float age = clock - ripples[i].z;
		if (ripples[i].w > 0.0 && age > 0.0 && age < 3.2) {
			float d = distance(wp.xz, ripples[i].xy);
			float ring = age * 3.6;
			float band = 1.0 - smoothstep(0.0, 1.4, abs(d - ring));
			h += sin((d - ring) * 5.0) * band * exp(-age * 1.2) * 0.16 * ripples[i].w;
		}
	}
	wp.y += h;
	wave_h = wave(wp.xz, TIME, dist) * swell;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	wpos = wp;
}

vec3 water_normal(vec2 p, float t, float dist) {
	float e = 0.7;
	float h0 = wave(p, t, dist);
	float hx = wave(p + vec2(e, 0.0), t, dist);
	float hz = wave(p + vec2(0.0, e), t, dist);
	float rip = 1.0 - smoothstep(40.0, 164.0, dist);
	float dx = (hx - h0) / e;
	dx += .047*sin(dot(p,vec2(.62,.28))+t*1.72+sin(p.y*.54))*(1.-flow);

	float dz = (hz - h0) / e;
	dx += sin(p.x * 2.3 + p.y * 1.1 + t * 5.0) * 0.13 * rip;
	dz += cos(p.x * 1.3 - p.y * 2.7 + t * 4.3) * 0.13 * rip;
	dx += sin(p.x * 5.1 - p.y * 3.3 + t * 7.0) * 0.05 * rip;
	dz += cos(p.x * 4.3 + p.y * 5.7 + t * 6.1) * 0.05 * rip;
	if (flow > 0.001) {
		vec2 fp = p - flow_dir * t * 2.4;
		dx += sin(fp.x * 4.1 + fp.y * 1.9 + t * 3.1) * 0.11 * rip * flow;
		dz += cos(fp.y * 4.7 - fp.x * 1.3 + t * 2.7) * 0.13 * rip * flow;
	}
	return normalize(vec3(-dx * 1.6, 1.0, -dz * 1.6));
}

void fragment() {
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wpos);
	float dist = distance(CAMERA_POSITION_WORLD, wpos);
	vec3 n = water_normal(wpos.xz, TIME, dist);
	if (rain > 0.01) {
		vec2 g = wpos.xz * 1.4;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float rnd = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
		float ph = fract(TIME * (0.7 + rnd) + rnd * 9.0);
		vec2 c = (vec2(fract(rnd * 13.0), fract(rnd * 7.0)) - 0.5) * 0.5;
		float ring = (1.0 - smoothstep(0.0, 0.07, abs(length(f - c) - ph * 0.44))) * (1.0 - ph);
		n = normalize(n + vec3(f.x - c.x, 0.0, f.y - c.y) * ring * rain * 2.4 * (1.0 - smoothstep(10.0, 42.0, dist)));
	}
	vec3 wn = normalize(mix(n,vec3(0.,1.,0.),.42*flow));

	float raw_depth = texture(depth_tex, SCREEN_UV).x;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw_depth * 2.0 - 1.0, 1.0);
	vec4 vp = INV_PROJECTION_MATRIX * ndc;
	float scene_z = -vp.z / max(vp.w, 0.0001);
	float thickness = max(scene_z + VERTEX.z, 0.0);

	vec2 ruv = SCREEN_UV + n.xz * 0.05 * clamp(thickness, 0.0, 1.6);
	vec3 behind = textureLod(screen_tex, clamp(ruv, vec2(0.002), vec2(0.998)), 0.0).rgb;

	float fres = mix(0.04, 1.0, pow(1.0 - clamp(dot(wn, vdir), 0.0, 1.0), 5.0));
	vec3 r = reflect(-vdir, wn);
	r.y = abs(r.y) + 0.02;
	vec2 suv = vec2(atan(r.x, r.z) * 0.159155 + 0.5, acos(clamp(normalize(r).y, 0.0, 1.0)) * 0.31831);
	vec3 sky = textureLod(sky_tex, suv, 3.0).rgb * brightness;
	// Retain a blue-green horizon even with the brightest sky exposure.
	float open_water = (1.-flow)*smoothstep(12.,82.,dist);
	sky = mix(sky, vec3(.045,.34,.52)*brightness, open_water*.42);

	float t_depth = 1.0 - exp(-thickness * 0.5);
	vec3 body = mix(shallow_color, deep_color, t_depth) * (0.5 + 0.5 * brightness);

	float ca = sin(wpos.x * 1.7 + TIME * 1.3 + sin(wpos.z * 1.1)) * sin(wpos.z * 1.9 - TIME * 1.1 + sin(wpos.x * 0.9));
	ca = pow(max(ca, 0.0), 3.0) * (1.0 - t_depth) * 2.2;

	float shore = 1.0 - smoothstep(0.0, 1.65, thickness);
	float crest = smoothstep(0.36, 0.56, wave_h);
	float foam = clamp(shore * (0.6 + 0.4 * sin(wpos.x * 2.1 + wpos.z * 1.7 + TIME * 2.8)) + crest * 0.71, 0.0, 1.0);
	foam *= smoothstep(0.2, 0.75, 0.5 + 0.5 * sin(wpos.x * 3.3 - wpos.z * 2.7 + TIME * 1.7));
	if (flow > 0.001) {
		vec2 fp = wpos.xz - flow_dir * TIME * 2.4;
		float streak = sin(fp.x * 2.1 + sin(fp.y * 0.9 + fp.x * 0.4) * 1.8 + TIME * 0.7);
		foam = clamp(foam + flow * smoothstep(0.5, 0.95, streak) * (0.09 + 0.26 * crest), 0.0, 1.0);
	}

	vec3 col = mix(behind, body, clamp(t_depth * 1.7 + 0.12, 0.0, 1.0));
	col = mix(col, foam_color * (0.55 + 0.45 * brightness), foam * 0.85);
	col = col*(.83+.16*flow)+shallow_color*ca*.36;
	col = mix(col,vec3(.018,.24,.235)*brightness,.38*flow);

	float alignment = max(dot(reflect(-vdir, wn),normalize(sun_dir)),0.);
	float spec = 1.6*pow(alignment,160.)+.32*pow(alignment,24.);
	col += vec3(.018,.095,.101)*brightness*open_water;

	ALBEDO = vec3(0.0);
	EMISSION = col * (1.0 - fres * 0.35) + min(sky,vec3(.64)) * fres * mix(.54,.21,flow) + sun_color * spec * brightness * (.32-.22*flow);
	if(reflect_banks){
		vec4 clip=bank_projection*vec4(wpos,1.);
		vec2 uv=clip.xy/max(.001,clip.w)*vec2(.5,-.5)+.5;
		vec2 edge=min(uv,1.-uv);
		float fade=smoothstep(.01,.09,min(edge.x,edge.y))*step(.01,clip.w);
		vec3 scene=texture(bank_image,uv+wn.xz*vec2(.018,.041)).rgb;
		EMISSION=mix(EMISSION,scene,fade*(.25+.59*fres)*(1.-foam*.8));
	}
	ROUGHNESS = mix(0.09, 0.5, foam);
	METALLIC = 0.0;
	SPECULAR = .22 - .18*flow;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALPHA = 1.0;
}
