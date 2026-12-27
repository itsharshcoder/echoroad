shader_type spatial;
render_mode unshaded;
varying vec3 point;
uniform float brightness = 1.0;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=point.xz;
	float t=TIME*.82;
	float a=sin(p.y*2.+sin(p.x*1.3+t)+t)*sin(p.x*.95-p.y*4.+t);
	float b=sin(p.x*.72+p.y*.41+t+a);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=brightness*(mix(vec3(.015,.5,.49),vec3(.24,.54,.67),f)+(.024*b+.03*a)+.42*smoothstep(.88,1.,a*b));
}
