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
	float i=float(INSTANCE_ID);
	float flock=INSTANCE_CUSTOM.b*4.;
	float theta=seconds*INSTANCE_CUSTOM.r+i*.36+flock*1.3+.12*sin(i+seconds*.66);
	float radius=100.*INSTANCE_CUSTOM.g*(.79+.2*sin(i*2.1+flock+seconds*.27));
	vec2 dir=vec2(cos(theta),sin(theta));
	float height_phase=theta*2.3+i*1.7;
	float bank=.25*cos(height_phase)-.15;
	VERTEX.y+=bank*VERTEX.x;
	VERTEX.xz=mat2(dir,vec2(dir.y,-dir.x))*VERTEX.xz+dir*radius;
	VERTEX.y+=3.4*sin(height_phase);
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.89;
	BACKLIGHT=COLOR.rgb*.23;
}
