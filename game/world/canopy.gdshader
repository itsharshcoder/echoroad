shader_type spatial;
render_mode cull_disabled;
uniform sampler2D diffuse : source_color,filter_linear_mipmap_anisotropic;
uniform float height;
varying float crown;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	crown=smoothstep(.0,height,VERTEX.y);
	float gust=sin(TIME*.76-dot(root.xz,vec2(.056,.028)));
	VERTEX.x+=height*crown*(.011*gust+.003*sin(TIME*3.2+VERTEX.z*9.));
}
void fragment(){
	vec4 leaf=texture(diffuse,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.44;
	ALBEDO=leaf.rgb*vec3(.78,.88,.68)*(.68+.32*crown);
	ROUGHNESS=.84;
	SPECULAR=.18;
	BACKLIGHT=ALBEDO*.27;
	if(!FRONT_FACING)NORMAL=-NORMAL;
}
