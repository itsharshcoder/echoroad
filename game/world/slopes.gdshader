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
	if (n.y < 0.) n = -n;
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

	float coarse = texture(rock_diff, wpos.xz * .004 + wpos.y * .001).g;
	float exposure = clamp(.62*coarse+.38*mask,0.,1.);
	float slope = smoothstep(.07,.34, grade + .38*(exposure-.38));
	float beach = 1. - smoothstep(.55,2.45,wpos.y + 1.3*(mask-.5));
	vec3 scrub = grass * mix(vec3(.22,.35,.19),vec3(.73,.77,.43),smoothstep(.24,.68,exposure));
	vec3 cliff = rock * mix(vec3(.37,.41,.4),vec3(.82,.74,.61),exposure);
	vec3 low = mix(mix(scrub,cliff,slope),sand*.93,beach);
	float alpine = smoothstep(55.,128.,wpos.y+50.*(exposure-.42));
	float snow = smoothstep(snow_line-12.,snow_line+8.,wpos.y+64.*(exposure-.4)-grade*113.);
	vec3 high = mix(rock*vec3(.43,.46,.51),vec3(.8,.84,.86),snow);
	float wet = wetness * (1.-alpine);
	ALBEDO = mix(low,high,alpine)*brightness*(.74+exposure*.4)*(1.-.25*wet);
	AO = .66+.34*smoothstep(.17,.64,exposure);
	AO_LIGHT_AFFECT = .32;
	SPECULAR = .046 + .09 * wet;
	ROUGHNESS = mix(.96,max(rr,.76),slope)-.24*wet;
	vec3 wn = normalize(n + mix(vec3(gn.x,0.,gn.y),vec3(rn.x,rn.y,0.),slope)*.27);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn,0.)).xyz);
}
