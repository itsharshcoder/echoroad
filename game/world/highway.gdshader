shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paving:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex:hint_normal,repeat_enable,filter_linear_mipmap;
uniform float wet=0.;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 uv=pos.xz*.18;
	vec3 grain=texture(paving,uv).rgb;
	float across=abs(UV.x);
	float aa=clamp(fwidth(across),.01,.27);
	vec3 col=grain*(.72+.14*texture(paving,uv*.13).r);
	float edge=1.-smoothstep(.075,.09+aa,abs(across-8.32));
	float median=1.-smoothstep(.055,.08+aa,abs(across-.14));
	float dash=(1.-smoothstep(.056,.066+aa,abs(across-4.15)))*step(5.,mod(UV.y,12.));
	col=mix(col,vec3(.92,.67,.26),median*.82);
	col=mix(col,vec3(.86,.84,.77),max(edge,dash)*.82);
	col=mix(col,grain*vec3(.91,.86,.72),smoothstep(8.68,9.5,across));
	ALBEDO=col*(1.-.27*wet);
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec2 relief=texture(normal_tex,uv).xy*2.-1.;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(relief.x,0.,relief.y,0.)).xyz*.13);
	ROUGHNESS=mix(.86,.34,wet);
}
