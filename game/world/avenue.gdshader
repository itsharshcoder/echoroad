shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pavement : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D field : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D grass_ao : repeat_enable, filter_linear_mipmap;
uniform float wetness;
uniform float evening;
#include "res://world/road_surface.gdshaderinc"
#include "res://world/ground_contact.gdshaderinc"
#include "res://world/street_mirror.gdshaderinc"
varying vec2 p;
// Large patches follow the land rather than resetting at streaming seams.
float patch_hash(vec2 v){
	vec3 f=fract(v.xyx*vec3(.1031,.11369,.13787));
	f+=dot(f,f.yzx+19.19);
	return fract((f.x+f.y)*f.z);
}
float meadow(vec2 v){
	vec2 i=floor(v),f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(patch_hash(i),patch_hash(i+vec2(1.,0.)),f.x),
		mix(patch_hash(i+vec2(0.,1.)),patch_hash(i+vec2(1.)),f.x),f.y);
}
void vertex(){p=VERTEX.xz;}
void fragment(){
	vec2 dist=abs(mod(p+60.,120.)-60.);
	vec2 artery=abs(mod(p+300.,600.)-300.);
	vec2 axes=mix(artery,dist,COLOR.r);
	float d=min(axes.x,axes.y);
	float s=axes.x<axes.y?p.y:p.x;
	float crossroad=max(axes.x,axes.y);
	vec2 rel=p-vec2(-120.,-4800.);
	float radius=length(rel);
	float diag=abs(rel.x+rel.y)*.707107;
	float along=(rel.x-rel.y)*.707107;
	float join=1.-smoothstep(334.,339.41,abs(along));
	float diagonal=(1.-smoothstep(7.65,8.,diag))*join;
	float aa=clamp(fwidth(d),.012,.25);
	vec3 grain=texture(pavement,p*.18).rgb;
	float patch=texture(field,p*.018).r;
	vec3 road=grain*(.62+.28*patch);
	float yard=COLOR.g;
	float curb=smoothstep(9.,9.2,d)*(1.-yard);
	// Agricultural back roads run between the arterials and meet the same
	// perimeter road as the town grid. All dimensions are in world metres.
	vec2 area=clamp(floor(p/2400.+.5),vec2(-1.,-2.),vec2(1.));
	vec2 city_abs=abs(p-area*2400.);
	float city_radius=(area.x==0.0 && area.y== -2.0) ? 960.0 : 480.0;
	float ring_dist=abs(max(city_abs.x,city_abs.y)-city_radius);
	float suburb=1.-smoothstep(-28.,42.,max(city_abs.x,city_abs.y)-city_radius+4.*(patch-.5));
	vec2 byway=abs(mod(p+120.,240.)-120.);
	float side_dist=min(byway.x,byway.y);
	float link=(1.-COLOR.r)*(1.-smoothstep(4.2,4.5,side_dist));
	float boundary=(1.-COLOR.r)*(1.-smoothstep(9.,9.2,ring_dist));
	curb*=1.-max(link,boundary);
	vec2 turf_uv=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.296;
	vec3 grass=texture(field,turf_uv).rgb;
	vec3 ground=mix(grass*vec3(.65,.75,.53),vec3(.33,.305,.27)*(.6+grain.r),suburb);
	float edge=1.-smoothstep(.066,.076+aa,abs(d-8.25));
	float stripe=1.-smoothstep(.055,.061+aa,abs(d-.15));
	float lane=(1.-smoothstep(.051,.067+aa,abs(d-4.2)))*step(3.8,mod(s,8.));
	float wear=clamp(.31+.51*grain.r+.32*patch,.22,.94);
	// Signed distance along the left-hand approach to a grid crossing.
	vec2 offset=mod(p+60.,120.)-60.;
	float approach=(axes.x<axes.y ? -offset.y : offset.x)*sign(offset.x*offset.y);
	float fade=suburb*(1.-yard)*(1.-smoothstep(36.,68.,length(VERTEX)));
	if(fade>.001 && d<9.){
		float tip=approach-19.;
		float lateral=abs(abs(d-4.2)-2.1);
		float arrow=max(lateral-(tip<1.55 ? .48*tip : .13),max(-tip,tip-4.6));
		float stopline=max(abs(approach-14.4)-.16,abs(d-4.2)-4.);
		float paint=1.-smoothstep(-aa,aa,min(arrow,stopline));
		float grate=max(abs(d-8.68)-.23,abs(mod(s+4.,24.)-12.)-.5);
		float slots=.37+.29*step(.49,fract(s*7.))*(1.-smoothstep(.04,.14,aa));
		road*=1.-fade*slots*(1.-smoothstep(-aa,aa,grate))*smoothstep(12.,14.,crossroad);
		road=mix(road,vec3(.86,.84,.78),fade*wear*paint);
	}
	road=mix(road,vec3(.95,.68,.29),stripe*wear*smoothstep(9.,10.,crossroad));
	road=mix(road,vec3(.86,.83,.73),max(edge,lane)*wear*smoothstep(9.,10.,crossroad));
	float walk=step(10.,crossroad)*step(crossroad,13.)*step(.52,fract(d*.95))*step(d,8.)*COLOR.r;
	road=mix(road,vec3(.78,.74,.68),walk*wear);
	float farm_lane=link*(1.-suburb)*smoothstep(9.,10.,d)*(1.-boundary);
	vec3 chip=grain*vec3(.87,.82,.72)*(.87+.28*patch);
	chip*=1.-.17*(1.-smoothstep(.0,.48,abs(side_dist-2.1)));
	road=mix(road,chip,farm_lane);
	float band=(1.-smoothstep(.055,.073+aa,abs(side_dist-3.89)))*smoothstep(4.,5.,max(byway.x,byway.y));
	road=mix(road,vec3(.89,.79,.58),wear*band*farm_lane);
	float ringline=1.-smoothstep(.06,.08+aa,abs(ring_dist-8.25));
	road=mix(road,vec3(.86,.83,.73),boundary*ringline*wear*smoothstep(4.,5.,d));
	vec3 lane_base=grain*(.57+.31*patch);
	float ink=1.-smoothstep(.06,.08+aa,abs(diag-.16));
	ink+=1.-smoothstep(.065,.08+aa,abs(diag-7.11));
	vec3 bazaar=mix(lane_base,vec3(.87,.72,.49),ink*wear*smoothstep(8.,12.,d));
	float ring=1.-smoothstep(12.9,13.4,radius);
	vec3 circle=mix(lane_base,vec3(.89,.74,.41),wear*(1.-smoothstep(.07,.12+aa,abs(radius-4.35))));
	road=mix(mix(road,bazaar,diagonal),circle,ring);
	curb*=1.-max(diagonal,ring);
	vec2 sol=p-vec2(-2400.,300.);
	float garden=(1.-smoothstep(44.,48.,abs(sol.y)))*smoothstep(11.5,12.5,abs(sol.x))*(1.-smoothstep(47.,49.,abs(sol.x)));
	vec3 turf=texture(field,p*.182).rgb*vec3(.56,.72,.45)*(.86+.42*patch);
	float lawn=COLOR.b*smoothstep(12.7,14.,axes.x)*smoothstep(10.,13.,axes.y);
	float planted=max(garden,lawn);
	float green=curb*max(1.-suburb,planted);
	ground=mix(ground,turf,planted);
	float ao=1.;
	float rough=.94;
	vec2 grad_x=dFdx(turf_uv),grad_y=dFdy(turf_uv);
	if(green>.001){
		float damp=meadow(p*.033)*.77+patch*.23;
		vec3 loam=vec3(.3,.211,.136)*(.62+grain.r);
		float shoulder=min(d-9.2,side_dist-4.4);
		float verge=(1.-smoothstep(.0,1.75,shoulder))*(1.-COLOR.r);
		float earth=clamp(.38*(1.-smoothstep(.11,.39,damp))+verge*(.38+.56*patch),0.,1.);
		ground*=mix(vec3(1.13,.96,.69),vec3(.67,.87,.77),damp);
		ground=mix(ground,loam,earth);
		float detail=green*(1.-smoothstep(19.,56.,length(VERTEX)));
		if(road_detail && detail>.01){
			vec2 slope=textureGrad(grass_normal,turf_uv,grad_x,grad_y).rg*2.-1.;
			slope=mat2(vec2(.8,-.6),vec2(.6,.8))*slope;
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,-slope.y)*detail*.46);
			rough=mix(rough,.51+.43*textureGrad(grass_rough,turf_uv,grad_x,grad_y).r,detail);
			ao=mix(1.,textureGrad(grass_ao,turf_uv,grad_x,grad_y).r,detail*.72);
		}
		rough-=wetness*(.08+.17*earth);
	}
	float shade=smoothstep(8.,15.,d)*smoothstep(7.,13.,diag)*COLOR.r*(1.-yard);
	ALBEDO=mix(road*(1.-wetness*.31),ground,curb)*(1.-.36*shade);
	vec2 light_grid=abs(mod(p+20.,40.)-20.);
	float pool=exp(-.039*((d-9.)*(d-9.)+min(light_grid.x,light_grid.y)*min(light_grid.x,light_grid.y)));
	EMISSION=vec3(1.,.62,.27)*pool*evening*.21*COLOR.r*(1.-yard);
	float market=(1.-smoothstep(18.,22.,diag))*join*smoothstep(19.,26.,radius);
	float edge_ao=smoothstep(6.2,10.4,diag);
	float lamps=exp(-.089*pow(abs(diag-8.2),2.))*(.57+.43*cos(along*.77));
	float stain=smoothstep(.22,.7,texture(field,p*.24).r);
	ALBEDO*=1.-market*(edge_ao*.57+stain*.16);
	EMISSION+=vec3(.35,.18,.065)*market*lamps*evening;
	ROUGHNESS=mix(.72+patch*.21-.48*wetness,rough,curb);
	float contact=ground_contact(p);
	ALBEDO*=1.-.39*contact;
	AO=clamp(ao*(1.-.23*shade)*(1.-.56*contact),.23,1.);
	AO_LIGHT_AFFECT=.19;
	asphalt_finish(p*.18,1.-curb,wetness,mat3(VIEW_MATRIX),length(VERTEX),NORMAL,ROUGHNESS,ALBEDO);
	street_reflection((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,VIEW,NORMAL,1.-curb,length(VERTEX),ROUGHNESS,ALBEDO,EMISSION);
}
