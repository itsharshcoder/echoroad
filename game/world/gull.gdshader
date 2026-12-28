shader_type spatial;
render_mode cull_disabled;
uniform float seconds;
void vertex() {
	float phase = float(INSTANCE_ID)*3.71;
	float t = seconds+phase;
	float stroke = sin(t*14.8)*smoothstep(.11,.64,sin(t*1.53));
	float reach = max(0.,abs(VERTEX.x)-.08);
	float fold = stroke*.68 + .1*sin(t*2.);
	VERTEX.y += reach*fold - pow(reach,2.)*.14*cos(t*14.8)*abs(stroke);
	VERTEX.x *= 1.-abs(fold)*reach*.3;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.89;
	BACKLIGHT=COLOR.rgb*.23;
}
