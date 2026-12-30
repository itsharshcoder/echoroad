shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D ripples : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D sky_map : source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 sun_vec=vec3(0.0,1.0,0.0);
uniform float daylight=1.;
uniform float storm=0.;
uniform bool lite=false;
uniform vec3 impact=vec3(0.);
uniform float age=0.;
varying vec3 ocean;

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
	float coast=min(4200.-abs(ocean.x),5400.-abs(ocean.z+1200.));
	float ring=0.;
	if(impact.z>0.){
		float r=length(ocean.xz-impact.xy)-age*3.6;
		ring=(1.-smoothstep(.0,.65,abs(r)))*(1.-smoothstep(.3,2.2,age));
	}
	vec3 n=normalize(vec3(wave.x,.79,wave.y));
	float angle=clamp(1.+dot(ray,n),0.,1.);
	float fres=.055+.87*pow(angle,4.);
	vec3 refl=reflect(ray,n);
	vec2 pano=vec2(atan(refl.x,-refl.z)/6.283185+.5,acos(clamp(abs(refl.y),0.,1.))/3.141593);
	vec3 sky=textureLod(sky_map,pano,lite?4.:2.8).rgb;
	vec3 water=mix(vec3(.026,.26,.29),vec3(.009,.072,.116),smoothstep(0.,21.,-coast+wave.x*3.));
	float white=1.-smoothstep(.02,1.85,abs(coast+wave.y*2.+sin(TIME*1.6+ocean.x*.51+ocean.z*.58)*.46));
	float sun=pow(max(0.,dot(refl,sun_vec)),168.)*(1.-storm);
	vec3 tint=mix(water,sky/(1.+sky*.4),fres)+vec3(1.,.77,.51)*sun;
	tint=mix(tint,vec3(.77,.85,.81),clamp(white*.64+ring,0.,1.));
	ALBEDO=mix(tint,vec3(.39,.54,.61),smoothstep(120.,2500.,dist)*.72)*daylight;
}
