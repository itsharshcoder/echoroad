shader_type spatial;
render_mode cull_disabled;
uniform float evening=0.;
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D stucco : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D siding : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world_point;
void vertex(){
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 cell=floor(UV);
	vec2 pane=fract(UV);
	int district=int(round(COLOR.a*16.))-1;
	bool local=district>=0 && district<12;
	float facade_seed=fract(sin(dot(COLOR.rgb,vec3(18.91,63.67,43.13)))*790.1);
	float seed=fract(sin(dot(cell,vec2(28.3,137.1))+facade_seed*325.)*3215.);
	float edge=min(pane.x,1.-pane.x);
	float aa=clamp(fwidth(UV.x),.006,.24);
	float glass=smoothstep(.027,.027+aa,edge)*smoothstep(.085,.15,pane.y)*(1.-smoothstep(.88,.94,pane.y));
	bool wood=district==0 || district==9;
	bool brick=district==2 || district==10;
	bool inset=wood || brick || district==5 || district==11 || district==8;
	if(inset){
		float reveal=district==5?.26:(brick?.13:.17);
		glass*=smoothstep(reveal,reveal+aa,edge)*smoothstep(.21,.26,pane.y);
		glass*=smoothstep(.013,.034,abs(.5-pane.x));
		if(district==8 || district==11){
			vec2 arch=vec2((pane.x-.5)*2.9,max(0.,pane.y-.64)*3.6);
			glass*=1.-smoothstep(.94,1.,length(arch));
		}
	}
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 coord = vec2(atan(reflected.x,reflected.z)*.159155+.5,acos(clamp(reflected.y,-1.,1.))*.31831);
	vec3 sky = min(textureLod(sky_tex,coord,4.).rgb,vec3(.9));
	// Trace to the side, rear or ceiling of a virtual room. The result is
	// stable in facade space, even on rounded corners and oblique views.
	vec3 norm=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
	vec2 ray=vec2(dot(eye,vec3(norm.z,0.,-norm.x)),eye.y)/max(.17,abs(dot(eye,norm)));
	vec2 rear=pane-ray*(.28+.31*seed);
	vec2 wall=smoothstep(vec2(.47),vec2(.54),abs(rear-.5));
	float inside = mix(pane.x,rear.x,.24);
	float curtains=smoothstep(.13+seed*.61,.2+seed*.61,inside)*(.68+.27*sin(inside*51.));
	float live=smoothstep(.65,.89,seed);
	float occlusion=1.-.62*smoothstep(.54,1.,pane.y);
	vec3 tint=mix(vec3(.034,.071,.09),vec3(.214,.213,.182),curtains*.71);
	float mullion=smoothstep(.014,.031+aa,abs(pane.x-.5));
	float transom=smoothstep(.014,.027+aa,abs(pane.y-.76));
	float framework=mix(1.,mullion*transom,step(.46,facade_seed));
	float room=(1.-.31*wall.x)*(1.-.44*wall.y)*framework;
	tint*=room;
	vec3 fill=COLOR.rgb*.46;
	if(local){
		vec2 tile=UV*vec2(1.28,1.53);
		vec3 finish=brick?texture(masonry,tile).rgb:(wood?texture(siding,tile).rgb:texture(stucco,tile).rgb);
		vec3 dust=texture(stucco,world_point.xz*.043+UV*.12).rgb;
		fill=COLOR.rgb*(vec3(.38)+finish*1.18)*(.85+.32*dust.r);
		float ledge=1.-smoothstep(.017,.059+aa,abs(pane.y-.07));
		fill=mix(fill,COLOR.rgb*.79,ledge*.56);
		occlusion*=mix(.53,1.,smoothstep(0.,.28,UV.y));
		if(inset)occlusion*=1.-.17*smoothstep(.81,.92,pane.y);
	}
	ALBEDO=mix(fill,tint,glass)*occlusion;
	ROUGHNESS=mix(.78,.23,glass);
	SPECULAR=.28;
	AO=occlusion;
	EMISSION=((vec3(.03,.053,.064)+sky*.29)*(1.-evening)*(.36+.64*pane.y)+
		mix(vec3(1.,.61,.24),vec3(.48,.66,.86),step(.92,seed))*live*room*evening*.68)*glass*occlusion;
}
