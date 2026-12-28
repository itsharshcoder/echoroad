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
uniform float contrast = 1.0;
uniform float warmth = 0.0;
uniform float night = 0.0;
uniform float rain = 0.;

uniform float flash = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (haze > 0.001) {
		float band = exp(-pow((uv.y - 0.62) * 5.5, 2.0)) + 0.22;
		uv.x += sin(uv.y * 140.0 + TIME * 7.0 + sin(uv.x * 40.0)) * 0.0016 * haze * band;
		uv.y += cos(uv.x * 90.0 + TIME * 5.5) * 0.0009 * haze * band;
	}
	uv = clamp(uv, vec2(0.001), vec2(0.999));

	// Chase camera exposure. Guard the car and central sightline.
	vec2 centre = vec2(0.5, 0.52);
	vec2 dir = uv - centre;
	float mask = smoothstep(.13,.47,abs(dir.x))+.68*smoothstep(.26,.52,abs(dir.y));
	float amt = speed_blur * min(1.,mask);
	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	if (amt > 0.001) {
		vec3 acc = col;
		for (int i = 1; i <= 5; i++) {
			vec2 p = clamp(uv - dir * (float(i) / 5.0) * amt * 0.046, vec2(0.001), vec2(0.999));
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
	// Add colour separation in midtones, leaving sky whites neutral.
	float mid = smoothstep(.06,.39,luma)*(1.-smoothstep(.63,.97,luma));
	col += mid * mix(vec3(.012,.006,-.006),vec3(-.012,.009,.021),rain);
	col *= 1.-.042*smoothstep(.82,1.,luma);
	col += warmth * (vec3(0.06, 0.028, -0.035) * smoothstep(0.42, 1.0, luma) + vec3(0.018, 0.023, 0.03) * (1.0 - smoothstep(0.0, 0.42, luma)));
	col += night * vec3(.006, .012, .024) * (1.0 - luma);
	// Preserve detail on the shaded side of buildings and in dark paint.
	col += vec3(.053,.068,.078)*(1.-smoothstep(.0,.32,luma))*(1.-night*.61);
	col += vec3(1.0, 0.32, 0.18) * flash * 0.4;
	float v = distance(uv, vec2(0.5, 0.5));
	col *= 1.0 - vignette * smoothstep(0.34, 0.98, v);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
