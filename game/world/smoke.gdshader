shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Soft billboard smoke and dust with depth fade (volumetric look for tyre
// smoke, dust plumes, exhaust and splashes).

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.86, 0.87, 0.9, 0.55);
uniform float soft_distance = 1.6;
uniform float density = 1.0;
uniform bool volume=false;
varying float radius;
varying float seed;

void vertex() {
	radius=length(MODEL_MATRIX[0].xyz)*.5;
	seed=float(INSTANCE_ID)*.303;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float puff = noise2(UV * 3.4 + vec2(TIME * 0.25, TIME * 0.17)) * 0.6 + noise2(UV * 7.1 - TIME * 0.3) * 0.4;
	float a = (1.0 - smoothstep(0.25, 1.0, r + (puff - 0.5) * 0.55)) * density;
	float raw = texture(depth_tex, SCREEN_UV).x;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw * 2.0 - 1.0, 1.0);
	vec4 vp = INV_PROJECTION_MATRIX * ndc;
	float scene_z = -vp.z / max(vp.w, 0.0001);
	float part_z = -VERTEX.z;
	float soft = clamp((scene_z - part_z) / soft_distance, 0.0, 1.0);
	// High: integrate extinction through the particle sphere up to the
	// opaque surface. The other presets keep the single-sample falloff.
	if(volume){
		float cap=sqrt(max(0.,1.-dot(p,p)));
		float start=max(-cap,(part_z-scene_z)/max(radius,.01));
		float step_z=max(0.,cap-start)/5.;
		float optical=0.;
		for(int i=0;i<5;i++){
			float z=start+(float(i)+.5)*step_z;
			float turbulence=noise2(p*2.7+vec2(z+seed,z*1.9-TIME*.65));
			float field=1.-dot(p,p)-z*z+.44*(turbulence-.5);
			optical+=max(field,0.)*(.4+turbulence)*step_z;
		}
		a=1.-exp(-optical*1.6*density);
		soft=1.;
	}
	ALBEDO = tint.rgb * (0.82 + 0.3 * puff);
	ALPHA = clamp(a * soft * tint.a * COLOR.a, 0.0, 1.0);
}
