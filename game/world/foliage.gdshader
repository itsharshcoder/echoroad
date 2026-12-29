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

uniform sampler2D canopy : source_color, filter_linear_mipmap, repeat_disable;
varying float ao_v;
varying vec3 variation;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = root.x * 0.21 + root.z * 0.17;
	float w = UV.y;
	float hue = sin(dot(root.xz,vec2(.436,1.24)));
	variation = mix(vec3(.76,.9,1.05),vec3(1.3,1.08,.81),.5+.5*hue);
	ph += dot(VERTEX.xz,vec2(.28,.31));
	float gust = sin(TIME * 1.3 * wind_time + ph) * 0.55 + sin(TIME * 2.9 * wind_time + ph * 1.7) * 0.28 + 0.42;
	gust += .68*sin(TIME*.76-dot(root.xz,vec2(.056,.028)))+.32*sin(TIME*1.72-dot(root.xz,vec2(.09,.05)));
	vec3 off = vec3(gust, sin(TIME * 2.2 * wind_time + ph + UV.x * 3.0) * 0.22, cos(TIME * 1.1 * wind_time + ph) * 0.6) * sway * w * w;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;
	ao_v = mix(0.42, 1.0, w);
}

void fragment() {
	float mask = 1.0;
	vec3 detail = vec3(1.);
	vec2 p = UV * 2.0 - 1.0;
	if (leaf_shape > 3.5 || (leaf_shape > .5 && leaf_shape < 2.5)) {
		vec4 branch = texture(canopy, UV);
		mask = branch.a;
		detail = branch.rgb;
	} else if (leaf_shape > 2.5) {
		float blade = (1.0 - UV.y) * 0.9 + 0.08;
		mask = step(abs(p.x), blade);
	} else {
		float a = atan(p.y,p.x);
		mask = step(length(p),.76+.2*cos(5.*a));
	}
	ALPHA = mask;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	vec3 col = COLOR.rgb * leaf_tint * variation * detail;
	col *= vec3(.92,.79,.81);
	if (leaf_shape > 3.5) {
		col *= .72 + .27*UV.y;
	} else if (leaf_shape > 1.5) {
		col *= vec3(.58,.72,.88);
	}
	col *= mix(0.82, 1.14, smoothstep(-0.6, 0.8, p.y));
	ALBEDO = col;
	ROUGHNESS = roughness;
	SPECULAR = .016;
	// Thin edges transmit more warm light than thick veins and shaded roots.
	float tissue = smoothstep(.05,.88,dot(detail,vec3(.24,.65,.11)))*ao_v;
	BACKLIGHT = col * vec3(1.32,1.11,.68) * translucency *
		(leaf_shape>3.5 ? .12 : mix(.13,.54,tissue));
	AO = ao_v * COLOR.a;
	vec3 n = vec3(sin(UV.x * 8.0 + TIME * 3.1 + UV.y * 3.0), 0.4, cos(UV.y * 6.0 + TIME * 2.4)) * flutter;
	vec3 up = (VIEW_MATRIX * vec4(0.,1.,0.,0.)).xyz;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL,up,.59) + n);
	AO_LIGHT_AFFECT = .36;
}
