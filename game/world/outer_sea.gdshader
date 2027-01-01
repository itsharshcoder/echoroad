shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
#include "res://world/wakes.gdshaderinc"
uniform sampler2D ripples : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D sky_map : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D seabed : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 sun_vec=vec3(0.0,1.0,0.0);
uniform float daylight=1.;
uniform float storm=0.;
uniform bool lite=false;
uniform vec3 impact=vec3(0.);
uniform float age=0.;
varying vec3 ocean;

// Shared inlet profile with Boundary.shoreline(). Varying both axes makes
// the same foam follow the shore at the four corners.
float inlet(float t){
	return 27.+11.*sin(t*.025)+5.*sin(t*.071)+2.*cos(t*.19);
}

// Nonlinear grid concentrates vertices near the vehicle. The sky and distant
// water meet at grazing angles without extending the world camera's far plane.
void vertex(){
	vec2 v=VERTEX.xz;
	vec2 v2=v*v;
	VERTEX.xz=v*(146.+14500.*v2*v2*v2);
	ocean=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float swell=sin(dot(ocean.xz,vec2(.29,.45))+TIME*1.33);
	VERTEX.y+=swell*(.052+.055*storm);
	ocean.y+=VERTEX.y;
	POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	POSITION.z=max(POSITION.z,-POSITION.w*.99998);
}

void fragment(){
	vec3 ray=ocean-CAMERA_POSITION_WORLD;
	float dist=length(ray);
	ray=normalize(ray);
	vec2 uv=ocean.xz*.071;
	vec2 wave=texture(ripples,uv+TIME*vec2(.021,.017)).xy-.5;
	if(!lite)wave+=.62*(texture(ripples,uv.yx*2.43+TIME*vec2(.008,-.029)).xy-.5);
	float coast=min(4200.-abs(ocean.x)-inlet(ocean.z),5400.-abs(ocean.z+1200.)-inlet(ocean.x));
	float ring=0.;
	float lace=smoothstep(.017,.135,abs(wave.x-.62*wave.y));
	if(impact.z>0.){
		vec2 d=ocean.xz-impact.xy;
		float r=length(d)-age*4.2+dot(wave,vec2(.91,1.17));
		float crest=1.-smoothstep(.03,.47,abs(r));
		float wake=(1.-smoothstep(.1,1.8,abs(r+.98)))*.42;
		ring=(crest*.4+wake)*(.18+.82*lace)*(1.-smoothstep(.18,1.68,age));
	}
	vec3 tyre=tyre_wake(ocean.xz,dist);
	ring+=tyre.z;
	wave+=tyre.xy;
	vec3 n=normalize(vec3(wave.x,.79,wave.y));
	float angle=clamp(1.+dot(ray,n),0.,1.);
	float fres=.055+.87*pow(angle,4.);
	vec3 refl=reflect(ray,n);
	vec2 pano=vec2(atan(refl.x,-refl.z)/6.283185+.5,acos(clamp(abs(refl.y),0.,1.))/3.141593);
	vec3 sky=textureLod(sky_map,pano,lite?4.:2.8).rgb;
	vec3 water=mix(vec3(.026,.26,.29),vec3(.009,.072,.116),smoothstep(0.,21.,-coast+wave.x*3.));
	float shallow=1.-smoothstep(0.,10.,-coast);
	if(shallow>.01){
		vec3 bed=texture(seabed,ocean.xz*.29+wave*.14).rgb;
		water=mix(water,bed*vec3(.51,.77,.75),shallow*.66);
	}
	float white=1.-smoothstep(.02,1.85,abs(coast+wave.y*2.+sin(TIME*1.6+ocean.x*.51+ocean.z*.58)*.46));
	float sun=pow(max(0.,dot(refl,sun_vec)),168.)*(1.-storm);
	vec3 tint=mix(water,sky/(1.+sky*.4),fres)+vec3(1.,.77,.51)*sun;
	tint=mix(tint,vec3(.77,.85,.81),clamp(white*(.19+.66*lace)+ring,0.,1.));
	ALBEDO=mix(tint,vec3(.32,.43,.52),smoothstep(120.,2500.,dist)*.72)*daylight;
}
