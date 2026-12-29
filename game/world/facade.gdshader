shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D packed_surface : hint_default_white, filter_linear_mipmap;
uniform sampler2D plaster : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D weathering : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 axis;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 base=texture(paint,UV).rgb;
	vec3 orm=texture(packed_surface,UV).rgb;
	float value=dot(base,vec3(.2126,.7152,.0722));
	vec2 tile=vec2(abs(axis.x)>abs(axis.z)?pos.z:pos.x,pos.y);
	float wall=smoothstep(.31,.84,value)*(1.-abs(axis.y));
	float grain=texture(weathering,tile*.37).r;
	float stain=texture(weathering,tile*vec2(.7,.088)).r;
	float foot=1.-smoothstep(0.,.88+.24*stain,pos.y);
	float glass=(1.-smoothstep(.035,.135,value))*smoothstep(.48,.95,1.-abs(axis.y))*
		max(1.-smoothstep(.22,.65,orm.g),smoothstep(.0,.022,base.b-base.r));
	vec3 wash=mix(vec3(1.),vec3(.68,.623,.535)*( .88+.23*grain+.08*stain),wall);
	vec3 tint=mix(base*wash,vec3(.047,.073,.089)+base*.43,glass);
	ALBEDO=tint*mix(vec3(1.),vec3(.63,.55,.43),foot)*mix(vec3(.54),vec3(1.),COLOR.rgb);
	AO=COLOR.r*(1.-.33*foot);
	ROUGHNESS=mix(clamp(orm.g+.09,.36,.91),.16,glass);
	METALLIC=clamp(orm.b*.16,0.,.18);
	SPECULAR=mix(.29,.68,glass);
	vec3 normal_tex=texture(relief,UV).rgb;
	normal_tex.xy+=wall*(texture(plaster,tile*.74).rg-.5)*.48;
	NORMAL_MAP=normal_tex;
	NORMAL_MAP_DEPTH=.74;
}
