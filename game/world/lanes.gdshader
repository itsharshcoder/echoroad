shader_type spatial;
render_mode cull_disabled;
uniform sampler2D asphalt : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color,repeat_enable,filter_linear_mipmap;
uniform float wetness;
uniform float evening;
#include "res://world/road_surface.gdshaderinc"
#include "res://world/ground_contact.gdshaderinc"
#include "res://world/street_mirror.gdshaderinc"
varying vec2 world;
void vertex(){world=VERTEX.xz;}
void fragment(){
	// UV stores east and north in metres. The mesh carries the sampled route.
	float x=UV.x;
	float depth=UV.y;
	float centre=COLOR.r*80.-40.;
	float width=COLOR.g*10.;
	float branch=COLOR.b>.5?1.:-1.;
	float across=x-centre;
	float junction=abs(mod(depth+60.,120.)-60.);
	float midway=abs(mod(depth,120.)-60.);
	float outer=120.-abs(x);
	float alley=abs(abs(x)-66.);
	float cross_dist=min(junction,outer);
	float main_dist=abs(across);
	float feed=max(midway-3.85,-across*branch);
	float edge=min(min(main_dist-width,cross_dist-9.),min(alley-3.55,feed));
	float aa=clamp(fwidth(edge),.02,.24);
	vec3 base=texture(asphalt,world*.185).rgb;
	vec3 stone=texture(paving,world*.26).rgb;
	float dust=texture(asphalt,world*.031).r;
	float shoulder=1.-smoothstep(.04,1.15,abs(edge));
	float track=1.-smoothstep(.2,.58,abs(abs(main_dist-width*.46)-.74));
	vec3 road=base*(.71+dust*.35+.18*shoulder-.102*track);
	float open=smoothstep(9.,10.,junction)*smoothstep(4.,5.,feed+3.85+step(across*branch,0.)*7.);
	float dash=step(3.,mod(depth,6.))*step(4.35,width);
	float line=(1.-smoothstep(.055,.064+aa,main_dist))*dash*open;
	float crossline=(1.-smoothstep(.05,.06+aa,cross_dist))*smoothstep(width+1.,width+2.,main_dist)*smoothstep(4.,5.,alley);
	float margin=(1.-smoothstep(.055,.07+aa,abs(edge+.39)))*smoothstep(1.,2.,abs(main_dist-width)+step(main_dist-width,0.)*4.);
	float zebra=step(.48,fract(across*.96))*step(10.,junction)*step(junction,12.5)*step(main_dist,width-.32);
	float paint=max(max(line,crossline),max(margin,zebra));
	road=mix(road,mix(vec3(.9,.84,.72),vec3(.99,.63,.16),max(line,crossline)),paint*(.43+.55*base.r));
	float path=smoothstep(-aa,aa,edge);
	ALBEDO=mix(road*(1.-wetness*.34),stone*vec3(.76,.68,.59),path);
	ROUGHNESS=mix(.78-.49*wetness+.14*dust,.84,path);
	SPECULAR=.24+.26*wetness;
	asphalt_finish(world*.185,1.-path,wetness,mat3(VIEW_MATRIX),length(VERTEX),NORMAL,ROUGHNESS,ALBEDO);
	float contact=ground_contact(world);
	ALBEDO*=1.-.36*contact;
	AO=(1.-path*.22*smoothstep(2.,4.,edge))*(1.-.51*contact);
	// Light falls from shop awnings spaced at twelve-metre bays.
	float bay=abs(mod(depth,12.)-6.);
	float spill=exp(-.17*pow(abs(main_dist-width-2.8),2.)-.056*bay*bay);
	EMISSION=vec3(.92,.53,.24)*spill*evening*(.24+wetness*.26)*(.45+stone.r)*open;
	street_reflection((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,VIEW,NORMAL,1.-path,length(VERTEX),ROUGHNESS,ALBEDO,EMISSION);
}
