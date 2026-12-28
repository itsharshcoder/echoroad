shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pavement : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D field : source_color, repeat_enable, filter_linear_mipmap;
uniform float wetness;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
	vec2 dist=abs(mod(p+60.,120.)-60.);
	vec2 artery=abs(mod(p+300.,600.)-300.);
	vec2 axes=mix(artery,dist,COLOR.r);
	float d=min(axes.x,axes.y);
	float s=axes.x<axes.y?p.y:p.x;
	float crossroad=max(axes.x,axes.y);
	float aa=clamp(fwidth(d),.012,.25);
	vec3 grain=texture(pavement,p*.18).rgb;
	float patch=texture(field,p*.018).r;
	vec3 road=grain*(.62+.28*patch);
	float yard=COLOR.g;
	float curb=smoothstep(9.,9.2,d)*(1.-yard);
	vec3 ground=mix(texture(field,p*.096).rgb*vec3(.56,.65,.44),vec3(.33,.305,.27)*(.6+grain.r),COLOR.r);
	float edge=1.-smoothstep(.066,.076+aa,abs(d-8.25));
	float stripe=1.-smoothstep(.055,.061+aa,abs(d-.15));
	float lane=(1.-smoothstep(.051,.067+aa,abs(d-4.2)))*step(3.8,mod(s,8.));
	float wear=.49+.45*grain.r;
	road=mix(road,vec3(.95,.68,.29),stripe*wear*smoothstep(9.,10.,crossroad));
	road=mix(road,vec3(.86,.83,.73),max(edge,lane)*wear*smoothstep(9.,10.,crossroad));
	float walk=step(10.,crossroad)*step(crossroad,13.)*step(.52,fract(d*.95))*step(d,8.)*COLOR.r;
	road=mix(road,vec3(.78,.74,.68),walk*wear);
	ALBEDO=mix(road*(1.-wetness*.31),ground,curb);
	ROUGHNESS=mix(.72+patch*.21-.48*wetness,.94,curb);
}
