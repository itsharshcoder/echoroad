shader_type spatial;
uniform sampler2D coat : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
void fragment(){
	vec3 sample_color=texture(coat,UV).rgb*COLOR.rgb;
	float luma=dot(sample_color,vec3(.26,.63,.11));
	vec3 tawny=mix(sample_color,vec3(luma),.52)*vec3(.77,.81,.85);
	ALBEDO=tawny+vec3(.006,.005,.004);
	ROUGHNESS=.87;
	SPECULAR=.19;
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.83;
}
