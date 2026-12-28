shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
// Integrate a pool of suspended dust/mist inside a small bounding box.
// End each ray at opaque geometry so the light cannot shine through cars.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 hue : source_color = vec3(1.,.67,.32);
uniform float amount = 0.;
uniform float height = 2.6;
void fragment(){
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD-center;
	vec3 dir = normalize((INV_VIEW_MATRIX*vec4(VERTEX,0.)).xyz);
	vec3 inv = 1./(dir + vec3(.000001));
	vec3 a = (-vec3(height*.5)-eye)*inv;
	vec3 b = ( vec3(height*.5)-eye)*inv;
	vec3 lo = min(a,b);
	vec3 hi = max(a,b);
	float entry = max(0.,max(lo.x,max(lo.y,lo.z)));
	float raw = textureLod(depth_tex,SCREEN_UV,0.).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,raw*2.-1.,1.);
	float limit = length(vp.xyz)/max(.00001,vp.w);
	float span = max(0., min(limit,min(hi.x,min(hi.y,hi.z)))-entry);
	float scatter = 0.;
	for (int i=0;i<10;i++){
		vec3 q = (eye+dir*(entry+span*(float(i)+.5)*.1))/height;
		float fall = .5-q.y;
		float r = length(q.xz)/(.059+.41*fall);
		scatter += (1.-smoothstep(.14,1.,r)) * (1.-smoothstep(.51,1.,fall))/(.075+fall*fall*2.);
	}
	ALBEDO = hue;
	ALPHA = min(.42, scatter*span*.1/height*amount);
}
