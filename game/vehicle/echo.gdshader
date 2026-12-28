shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 hue : source_color = vec3(.62,.46,1.);

void fragment() {
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float strip = 1.-smoothstep(.0,.04,abs(UV.y-.5));
	ALBEDO = hue*(.55+.9*edge+.12*strip)+vec3(.38*edge);
	ALPHA = .24+.53*edge;
}
