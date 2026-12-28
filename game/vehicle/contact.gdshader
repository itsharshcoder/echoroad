shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Soft contact shadow projected under each vehicle (blob shadows on Low).

uniform float strength = 0.72;
uniform float spread = 0.94;

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d = length(pow(q, vec2(3.0)));
	float a = (1.0 - smoothstep(0.1, spread, d));
	ALBEDO = vec3(0.004, 0.01, 0.02);
	float tyre = 1.-smoothstep(.055,.23,length((q-vec2(.58,.517))*vec2(.94,1.64)));
	ALPHA = min(.95,strength*a*a*(3.-2.*a)+tyre*.6);
}
