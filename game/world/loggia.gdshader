shader_type spatial;
render_mode cull_disabled;
uniform float evening=0.;
void fragment(){
	vec2 cell=floor(UV);
	vec2 pane=fract(UV);
	float seed=fract(sin(dot(cell,vec2(28.3,137.1)))*3215.);
	float edge=min(pane.x,1.-pane.x);
	float aa=clamp(fwidth(UV.x),.006,.24);
	float glass=smoothstep(.027,.027+aa,edge)*smoothstep(.085,.15,pane.y)*(1.-smoothstep(.88,.94,pane.y));
	float curtains=smoothstep(.13+seed*.61,.2+seed*.61,pane.x);
	float live=smoothstep(.65,.89,seed);
	float occlusion=1.-.62*smoothstep(.54,1.,pane.y);
	vec3 tint=mix(vec3(.034,.071,.09),vec3(.214,.213,.182),curtains*.71);
	vec3 fill=COLOR.rgb*.46;
	ALBEDO=mix(fill,tint,glass)*occlusion;
	ROUGHNESS=mix(.78,.23,glass);
	SPECULAR=.28;
	AO=occlusion;
	EMISSION=(vec3(.05,.078,.104)*(1.-evening)*(.36+.45*pane.y)+
		mix(vec3(1.,.61,.24),vec3(.48,.66,.86),step(.92,seed))*live*evening*.68)*glass*occlusion;
}
