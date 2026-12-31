shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pavement:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D field:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D crags:source_color,repeat_enable,filter_linear_mipmap;
uniform float wetness;
#include "res://world/ground_contact.gdshaderinc"
#include "res://world/road_surface.gdshaderinc"
uniform sampler2D rock_ao : repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_rough : repeat_enable,filter_linear_mipmap;
uniform sampler2D rock_normal : hint_normal,repeat_enable,filter_linear_mipmap;
varying float altitude;
varying vec2 p;
varying float incline;
void vertex(){
	altitude=VERTEX.y;
	p=VERTEX.xz;
	incline=1.-abs(NORMAL.y);
}
float path(float z){
	float t=clamp((-z-3000.)/1200.,0.,1.);
	return sin(t*18.849556)*161.*smoothstep(0.,.15,t)*smoothstep(0.,.15,1.-t);
}
void fragment(){
	bool ridge=p.x>0.;
	vec2 loc=p-(ridge?vec2(3300.,-3600.):vec2(-3300.,0.));
	float outer=min(300.-abs(loc.x),600.-abs(loc.y));
	float across=abs(loc.x);
	if(ridge){
		float slope=(path(p.y+1.)-path(p.y-1.))*.5;
		across=abs(loc.x-path(p.y))*inversesqrt(1.+slope*slope);
	}
	float radius=ridge?5.65:21.;
	float junction=min(outer,ridge?1000.:abs(loc.y));
	float road=min(across-radius,junction-9.);
	float aa=clamp(fwidth(across),.015,.32);
	vec3 grain=texture(pavement,p*.19).rgb;
	vec3 moss=texture(field,p*.108).rgb;
	float patch=texture(field,p*.012).r;
	vec2 rock_uv=p*.13+altitude*vec2(.021,.091);
	vec3 soil=texture(crags,rock_uv).rgb*vec3(.52,.57,.6);
	float strata=sin(altitude*.83+p.x*.21+patch*6.);
	soil*=.85+.14*strata+.17*patch;
	float mask=smoothstep(-.09,.53,road+(moss.r-.4)*.42);
	vec3 turf=mix(moss*vec3(.32,.48,.34)*(.57+patch*.91),soil,smoothstep(.035,.29,incline+patch*.046));
	vec3 terrain=mix(soil*.8,turf,smoothstep(.25,2.7,road+patch));
	float line=1.-smoothstep(.08,.1+aa,abs(across-radius+.54));
	float divider=(1.-smoothstep(.09,.115+aa,abs(across-.14)))*(ridge?1.:step(7.,mod(p.y,26.)));
	if(!ridge && abs(loc.y)>455. && abs(loc.y)<513. && across<16.){
		line=max(line,step(1.4,mod(across,3.2)));
	}
	float gate=abs(abs(loc.y)-(ridge?580.:500.));
	if(gate<1.2 && across<radius-.6){
		float squares=mod(floor((loc.y+.6)*2.)+floor(loc.x*2.),2.);
		line=max(line,(1.-smoothstep(.51,.56+aa,gate))*squares);
	}
	vec3 paint=mix(vec3(.84,.8,.7),vec3(.97,.62,.18),float(ridge)*divider);
	float tyre=(1.-smoothstep(.19,.51,abs(across-(ridge?2.4:4.3))))*(ridge?.07:.18);
	vec3 asphalt=mix(grain*(.64+.18*patch-tyre),paint,max(line,divider)*(.45+.46*grain.r)*smoothstep(9.,12.,junction));
	ALBEDO=mix(asphalt*(1.-wetness*.32),terrain,mask);
	ROUGHNESS=mix(.73-.46*wetness+.13*grain.r,.92,mask);
	float shadow=ground_contact(p);
	AO=1.-.62*shadow;
	ALBEDO*=1.-.39*shadow;
	float dist=length(VERTEX);
	asphalt_finish(p*.19,1.-mask,wetness,mat3(VIEW_MATRIX),dist,NORMAL,ROUGHNESS,ALBEDO);
	float cliff=mask*smoothstep(.03,.25,incline)*(1.-smoothstep(43.,96.,dist));
	if(road_detail && cliff>.001){
		vec2 slope=texture(rock_normal,rock_uv).rg*2.-1.;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,-slope.y)*cliff*.48);
		AO*=mix(1.,texture(rock_ao,rock_uv).r,cliff);
		ROUGHNESS=mix(ROUGHNESS,texture(rock_rough,rock_uv).r,cliff);
	}
}
