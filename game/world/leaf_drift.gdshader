shader_type spatial;
render_mode cull_disabled;
uniform vec3 focus;
uniform float storm;
float rand1(float x){return fract(sin(x*19.32)*2381.07);}
void vertex(){
	float k=float(INSTANCE_ID)+.7;
	float t=TIME*(.77+.41*rand1(k));
	float life=fract(t*.084+rand1(k+4.));
	float angle=t*3.1+k;
	vec3 drift=vec3(t*(1.7+storm*1.3)+sin(t+k),0.,.51*t+sin(.83*t+k)*1.6);
	vec3 p=vec3(rand1(k+1.),0.,rand1(k+2.))*52.+drift;
	p.xz=mod(p.xz-focus.xz+26.,52.)-26.;
	p.y=.13+11.*pow(1.-life,1.45)+sin(angle)*.08;
	VERTEX.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xy;
	VERTEX.z+=sin(angle*.7)*VERTEX.x;
	VERTEX*=smoothstep(.0,.09,life)*(1.-smoothstep(.91,1.,life))*(1.-smoothstep(20.,26.,length(p.xz)));
	VERTEX+=focus+p;
	COLOR.rgb=mix(vec3(.48,.31,.08),vec3(.91,.67,.25),rand1(k+11.));
}
void fragment(){
	if(abs(UV.y-.5)>.44*sin(UV.x*3.14159))discard;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.88;
}
