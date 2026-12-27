shader_type spatial;
render_mode cull_disabled;

// Each window stores its own lamp colour and occupancy in the vertex tint.
uniform float evening = 0.0;
void fragment() {
	float seed = fract(COLOR.g * 32.1 + COLOR.b * 6.3);
	float x = abs(UV.x-.5);
	float drape = smoothstep(.28+seed*.14,.43+seed*.05,x);
	float folds = .5+.4*sin(UV.x*61. + seed*18.);
	float rail = min(abs(UV.y-.71),abs(UV.x-.5));
	float frame = smoothstep(.013,.026,rail);
	float lamp = .45+.55*smoothstep(.02,.8,UV.y);
	float cloth = mix(1.,.28+folds*.35,drape);
	float blinds = 1.-.31*step(.56,seed)*step(.53,fract(UV.y*9.))*step(.34,UV.y);
	ALBEDO = mix(vec3(.047,.087,.12),vec3(.34,.31,.25),drape*folds)*frame;
	ROUGHNESS = .31;
	SPECULAR = .15;
	EMISSION = COLOR.rgb*COLOR.a*evening*frame*lamp*cloth*blinds;
}
