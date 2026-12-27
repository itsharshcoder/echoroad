shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float d=length(pow(q,vec2(3.)));
	ALBEDO=vec3(.003,.008,.016);
	ALPHA=.86*(1.-smoothstep(.11,.95,d));
}
