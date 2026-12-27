shader_type spatial;
render_mode cull_disabled;
uniform vec3 lacquer : source_color;
uniform sampler2D scenery : filter_linear_mipmap,repeat_enable;
uniform bool tinted=false;
uniform float daylight=1.;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
	float f=pow(1.-abs(dot(VIEW,n)),3.);
	vec2 sphere=vec2(atan(r.x,r.z)*.159155+.5,acos(clamp(r.y,-1.,1.))*.31831);
	vec3 sky=textureLod(scenery,sphere,1.5).rgb;
	vec3 land=vec3(.024,.037,.065)*(1.+.55*sin(r.x*36.+r.z*14.));
	vec3 reflected=mix(land,sky,smoothstep(.06,.11,r.y+.05*sin(r.x*8.)));
	ALBEDO=lacquer*(tinted?1.:.78);
	ROUGHNESS=tinted?.12:.24;
	METALLIC=tinted?.68:.43;
	EMISSION=daylight*min(reflected,vec3(2.))*(tinted?.084+f*.31:.019+f*.28);
}
