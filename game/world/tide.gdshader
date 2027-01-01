shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
#include "res://world/wakes.gdshaderinc"
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float brightness=1.;
uniform float rain=0.;
uniform vec3 sun_dir=vec3(.85,.42,.3);
uniform vec3 sun_color : source_color=vec3(1.,.9,.75);
varying vec3 world_pos;

void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 view=CAMERA_POSITION_WORLD-world_pos;
	vec2 p=world_pos.xz;
	vec3 wake=tyre_wake(p,length(view));
	// Small capillary waves on a shallow film. Blend over the road itself
	// so paint lines, shadows and tyres stay registered with the pavement.
	vec2 waves=sin(p*vec2(3.1,5.4)+p.yx*.84+TIME*vec2(.84,-1.16))*.022;
	waves+=cos(p.yx*vec2(7.7,9.1)+TIME*1.32)*(.008+.009*rain);
	vec3 n=normalize(vec3(waves.x+wake.x,1.,waves.y+wake.y));
	vec3 ray=reflect(-normalize(view),n);
	float edge=abs(UV.x*2.-1.)+.014*sin(p.x*4.+p.y*1.7+TIME);
	float fres=pow(1.-clamp(dot(n,normalize(view)),0.,1.),4.);
	vec2 uv=vec2(atan(ray.x,ray.z)*.159155+.5,acos(clamp(abs(ray.y),0.,1.))*.31831);
	vec3 sky=textureLod(sky_tex,uv,4.).rgb;
	vec3 film=mix(vec3(.034,.104,.125),sky/(1.+sky),.18+.49*fres);
	float glint=pow(max(dot(ray,normalize(sun_dir)),0.),110.);
	ALBEDO=mix(film+sun_color*glint*.32,vec3(.75,.88,.91),clamp(wake.z,0.,1.))*brightness;
	ALPHA=clamp(.31+.29*fres+.6*wake.z,0.,.96)*(1.-smoothstep(.86,1.,edge));
}
