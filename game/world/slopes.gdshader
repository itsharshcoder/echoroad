shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D field : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 point;
varying float grade;
void vertex(){
	point=VERTEX;
	grade=1.-abs(NORMAL.y);
}
void fragment(){
	vec2 p=point.xz+point.y*vec2(.32,-.65);
	vec3 grit=texture(stone,p*.113).rgb;
	vec3 scrub=texture(field,p*.084).rgb;
	float mask=texture(field,p*.013).r;
	float slope=smoothstep(.07,.46,grade+.46*(mask-.4)+.5*(scrub.r-.38));
	vec3 leaves=scrub*mix(vec3(.12,.27,.095),vec3(.92,.92,.38),smoothstep(.18,.62,mask));
	vec3 cliff=grit*vec3(.77,.73,.66);
	float fogline=smoothstep(32.,102.,point.y);
	float snow=smoothstep(91.,156.,point.y+46.*(grit.r-.39)-grade*60.);
	vec3 tint=mix(vec3(.66,.80,.73),vec3(.95,.93,1.),fogline);
	ALBEDO=mix(mix(leaves,cliff,slope)*tint,grit+.36,snow);
	ROUGHNESS=.93;
}
