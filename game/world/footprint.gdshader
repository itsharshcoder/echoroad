shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform float strength = .55;
void fragment() {
	vec2 d = abs(UV*2.-1.);
	float edge = length(d*d);
	ALBEDO = vec3(.013,.011,.009);
	ALPHA = strength * (1.-smoothstep(.04,1.,edge));
}
