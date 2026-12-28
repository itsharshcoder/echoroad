shader_type spatial;
render_mode cull_disabled;

uniform float gust_speed = 0.92;
void vertex() {
	float phase = COLOR.a * 31.0;
	float wave = TIME * gust_speed + phase;
	float gust = pow(max(sin(wave * .53), 0.), 7.);
	VERTEX.xz += vec2(.42 * sin(wave), .73 * cos(wave)) * gust;
	VERTEX.y += gust * (.19 + .16 * sin(wave * 5. + UV.x * .19));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .83;
}
