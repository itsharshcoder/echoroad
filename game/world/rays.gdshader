shader_type canvas_item;
// Full-screen post-process: god rays, radial speed blur, heat haze, soft
// depth-of-field approximation, teal-orange colour grading and vignette.

// All samples use the base level. Avoid building a full-screen mip chain.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 sun_uv = vec2(0.5, 0.2);
uniform bool economy=false;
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

vec3 glow_sample(vec2 coord){
	vec3 rgb=textureLod(screen_tex,coord,0.).rgb;
	float peak=max(rgb.r,max(rgb.g,rgb.b));
	return rgb*smoothstep(.69,.99,peak);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (haze > 0.001) {
		float h = (uv.y - .51) * 11.;
		float band = exp(-h*h) * (1.-.85*smoothstep(.54,.68,uv.y));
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
	float focus = smoothstep(0.2, 0.62, length((uv - .5) * vec2(1., .86)));
	float dof_amt = dof * focus;
	if (dof_amt > 0.002) {
		vec3 dacc = col;
		float rad = 0.013 * dof_amt;
		vec2 offset = rad*vec2(SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y,1.);
		dacc += textureLod(screen_tex,uv+offset,0.).rgb;
		dacc += textureLod(screen_tex,uv-offset,0.).rgb;
		offset.x *= -1.;
		dacc += textureLod(screen_tex,uv+offset,0.).rgb;
		dacc += textureLod(screen_tex,uv-offset,0.).rgb;
		col = dacc * .2;
	}

	// God rays: bright sky pixels smeared toward the sun.
	vec2 to_sun = sun_uv - uv;
	float radius=length(to_sun*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.));
	float falloff = 1. - smoothstep(.14,.82,radius);
	if (sun_amount * rays * falloff > .0001) {
		vec3 shaft = vec3(0.0);
		int taps=economy ? 3 : 7;
		for (int i = 1; i <= taps; i++) {
			float t = float(i) / float(taps);
			vec2 p = uv + to_sun * t * 0.8;
			vec2 border=min(p,1.-p);
			vec3 s = textureLod(screen_tex, p, 0.0).rgb;
			float lum = dot(s, vec3(0.3, 0.6, 0.1));
			float k = smoothstep(0.68, 1.12, lum) * (1.0 - t * 0.72)*smoothstep(.0,.025,min(border.x,border.y));
			shaft += s * k;
		}
		// A thin sun-facing veil builds in damp air. Radial source samples
		// occlude the veil behind buildings and tall roadside foliage.
		float veil=exp(-radius*5.)*(.38+1.2*rain+.51*warmth);
		col += shaft * ((2.4+veil) / float(taps)) * sun_amount * rays * falloff;
	}
	// Narrow optical spread for signs and headlamps on the mobile renderer.
	// Restrict to twilight so this cost replaces the daylight shaft pass.
	if(!economy && night>.18 && sun_amount<.05){
		vec2 texel=SCREEN_PIXEL_SIZE*clamp(.0023/SCREEN_PIXEL_SIZE.y,1.15,3.4);
		vec3 halo=glow_sample(uv+texel)+glow_sample(uv-texel);
		texel.x=-texel.x;
		halo+=glow_sample(uv+texel)+glow_sample(uv-texel);
		col+=halo*max(vec3(0.),1.-col)*.058*smoothstep(.18,.72,night);
	}

	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	// Add colour separation in midtones, leaving sky whites neutral.
	float mid = smoothstep(.06,.39,luma)*(1.-smoothstep(.63,.97,luma));
	col += .32 * mid * mix(vec3(.012,.006,-.006),vec3(-.012,.009,.021),rain);
	col *= 1.-.042*smoothstep(.82,1.,luma);
	col += warmth * (vec3(.052,.024,-.031) * mid + vec3(.008,.014,.026) * (1.-smoothstep(.0,.42,luma)));
	col += night * vec3(.006, .012, .024) * (1.0 - luma);
	// Preserve detail on the shaded side of buildings and in dark paint.
	col += vec3(.038,.042,.045)*(1.-smoothstep(.0,.32,luma))*(1.-night*.61);
	col += vec3(1.0, 0.32, 0.18) * flash * 0.4;
	float v = distance(uv, vec2(0.5, 0.5));
	col *= 1.0 - vignette * smoothstep(0.34, 0.98, v);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
