// Shared by district streets and market lanes. Use the existing paint capture
// in rain. Rough aggregate breaks up the image between smoother puddles.
uniform bool street_active=false;
uniform sampler2D street_image : source_color, filter_linear, repeat_disable;
uniform mat4 street_projection;
void street_reflection(vec3 at,vec3 eye,vec3 n,float road,float dist,float rough,inout vec3 base,inout vec3 glow){
	if(street_active && road>.001 && dist<58.){
		vec4 clip=street_projection*vec4(at,1.);
		vec2 uv=clip.xy/max(.001,clip.w)*vec2(.5,-.5)+.5;
		vec2 rim=min(uv,1.-uv);
		float fade=smoothstep(.012,.075,min(rim.x,rim.y))*(1.-smoothstep(32.,58.,dist));
		float pool=1.-smoothstep(.12,.43,rough);
		float grazing=pow(1.-clamp(dot(eye,n),0.,1.),3.);
		float strength=road*fade*smoothstep(.18,.84,wetness)*(.045+.42*pool*pool)*(.46+.54*grazing);
		vec2 warp=n.xy*vec2(.016,-.003)*(1.+rough);
		vec3 reflected=texture(street_image,uv+warp).rgb;
		base*=1.-strength*.79;
		glow+=reflected*strength;
	}
}
