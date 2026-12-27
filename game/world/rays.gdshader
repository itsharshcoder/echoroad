shader_type canvas_item;
// Full-screen post-process: god rays, radial speed blur, heat haze, soft
// depth-of-field approximation, teal-orange colour grading and vignette.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 sun_uv = vec2(0.5, 0.2);
uniform float sun_amount = 0.0;
uniform float rays = 0.55;
uniform float haze = 0.0;
uniform float speed_blur = 0.0;
uniform float dof = 0.0;
uniform float vignette = 0.3;
uniform float saturation = 1.0;
uniform float contrast = 1.015;
uniform float warmth = 0.0;
uniform float night = 0.0;
uniform float grain = 0.003;
uniform float flash = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (haze > 0.001) {
		float band = exp(-pow((uv.y - 0.62) * 5.5, 2.0)) + 0.22;
		uv.x += sin(uv.y * 140.0 + TIME * 7.0 + sin(uv.x * 40.0)) * 0.0016 * haze * band;
		uv.y += cos(uv.x * 90.0 + TIME * 5.5) * 0.0009 * haze * band;
	}
	uv = clamp(uv, vec2(0.001), vec2(0.999));

	// Radial speed blur (per-object motion blur approximation).
	vec2 centre = vec2(0.5, 0.52);
	vec2 dir = uv - centre;
	float amt = speed_blur * smoothstep(0.26, 0.62, length(dir));
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	if (amt > 0.001) {
		vec3 acc = col;
		for (int i = 1; i <= 5; i++) {
			vec2 p = clamp(uv - dir * (float(i) / 5.0) * amt * 0.062, vec2(0.001), vec2(0.999));
			acc += textureLod(screen_tex, p, 0.0).rgb;
		}
		col = acc / 6.0;
	}

	// Soft depth-of-field approximation: blur away from the centre focus band.
	float focus = smoothstep(0.2, 0.62, distance(uv * vec2(1.0, 0.86), vec2(0.5, 0.5)));
	float dof_amt = dof * focus;
	if (dof_amt > 0.002) {
		vec3 dacc = col;
		float rad = 0.013 * dof_amt;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + 0.39;
			vec2 p = clamp(uv + vec2(cos(a), sin(a)) * rad, vec2(0.001), vec2(0.999));
			dacc += textureLod(screen_tex, p, 0.0).rgb;
		}
		col = dacc / 9.0;
	}

	// God rays: bright sky pixels smeared toward the sun.
	if (sun_amount > 0.001 && rays > 0.001) {
		vec2 to_sun = sun_uv - uv;
		float radius = length(to_sun*vec2(1.77778,1.));
		float edge_light = smoothstep(.47,.78,dot(col,vec3(.26,.62,.12)))*(1.-smoothstep(.02,.22,warmth));
		col += vec3(1.,.85,.55)*sun_amount*edge_light*(1.-smoothstep(.009,.016,radius)+.48*exp(-radius*16.));
		vec3 shaft = vec3(0.0);
		for (int i = 1; i <= 10; i++) {
			float t = float(i) / 10.0;
			vec2 p = clamp(uv + to_sun * t * 0.8, vec2(0.001), vec2(0.999));
			vec3 s = textureLod(screen_tex, p, 0.0).rgb;
			float lum = dot(s, vec3(0.3, 0.6, 0.1));
			float k = smoothstep(0.68, 1.12, lum) * (1.0 - t * 0.72);
			shaft += s * k;
		}
		float falloff = 1.0 - smoothstep(0.3, 1.25, length(to_sun));
		col += shaft * (1.0 / 10.0) * sun_amount * rays * (0.4 + 0.6 * falloff) * 2.4;
	}

	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col += warmth * (vec3(0.06, 0.028, -0.035) * smoothstep(0.42, 1.0, luma) + vec3(-0.02, 0.008, 0.04) * (1.0 - smoothstep(0.0, 0.42, luma)));
	col += night * vec3(-0.012, 0.0, 0.035) * (1.0 - luma);
	col += vec3(1.0, 0.32, 0.18) * flash * 0.4;
	float v = distance(uv, vec2(0.5, 0.5));
	col *= 1.0 - vignette * smoothstep(0.34, 0.98, v);
	float g = fract(sin(dot(uv * vec2(1920.0, 1080.0) + TIME * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += g * grain;
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
