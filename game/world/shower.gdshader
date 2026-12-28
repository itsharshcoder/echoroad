shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Wrap a fixed cloud of world-space streaks around the camera on the GPU.
uniform float clock = 0.;
uniform float rain = 0.;
uniform float speed = 0.;
varying float opacity;
void vertex(){
	vec3 seed = MODEL_MATRIX[3].xyz;
	float rate = 12.+fract(seed.z*7.13)*7.;
	vec3 wind = vec3(1.3,-rate,-1.1);
	vec3 local = mod(seed + wind*clock - CAMERA_POSITION_WORLD + vec3(16.,6.,16.),vec3(32.,12.,32.))-vec3(16.,6.,16.);
	vec3 pos = (VIEW_MATRIX*vec4(CAMERA_POSITION_WORLD+local,1.)).xyz;
	float dist = length(pos);
	vec3 delta = (VIEW_MATRIX*vec4(wind,0.)).xyz+vec3(0.,0.,speed);
	vec2 slope = delta.xy+pos.xy*delta.z/max(.6,-pos.z);
	vec2 normal = normalize(vec2(-slope.y,slope.x)+.00001);
	pos.xy += slope * VERTEX.y * .01 + normal * VERTEX.x * (.009+.0013*dist);
	opacity = rain*.33*smoothstep(.85,3.8,-pos.z)*(1.-smoothstep(10.,16.,dist));
	POSITION = PROJECTION_MATRIX*vec4(pos,1.);
}
void fragment(){
	ALBEDO = vec3(.7,.85,1.);
	ALPHA = opacity*(1.-abs(UV.y*2.-1.));
}
