shader_type spatial;
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable;
render_mode cull_disabled;

// Unit-depth rooms behind each pane. Resolve the view in the pane's UV
// frame, including mirrored fronts and the angled sides of projecting bays.
uniform float evening = 0.0;
uniform bool interior = true;

float panel(vec2 uv, vec2 center, vec2 half_size) {
	vec2 edge = abs(uv-center)-half_size;
	return 1.-smoothstep(-.008,.008,max(edge.x,edge.y));
}

void fragment() {
	float seed = fract(COLOR.g * 32.1 + COLOR.b * 6.3);
	float power = COLOR.a*evening;
	vec3 room = vec3(.074,.115,.136);
	vec3 glow = COLOR.rgb * power;
	if (interior) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec2 du = dFdx(UV);
		vec2 dv = dFdy(UV);
		float orient = sign(du.x*dv.y-du.y*dv.x);
		vec3 right = normalize(dx*dv.y-dy*du.y)*orient;
		vec3 up = normalize(dy*du.x-dx*dv.x)*orient;
		vec2 ray = -vec2(dot(VIEW,right),dot(VIEW,up)) / max(.09,abs(dot(VIEW,NORMAL)));
		vec2 edge = (step(vec2(0.),ray)-UV)/max(abs(ray),vec2(.0001))*sign(ray);
		float depth = .62+.38*seed;
		float t = min(depth,min(edge.x,edge.y));
		vec2 hit = UV+ray*t;
		float back = step(depth,t);
		float side = (1.-back)*step(edge.x,edge.y);
		vec2 wall = vec2(mix(t/depth,hit.x,back),hit.y);
		float vertical = back+side;
		// Plaster, a timber dado, framed pictures and a hanging pendant.
		float value = mix(.21,.63,hit.y)*mix(.55,1.,vertical);
		value *= .65+.35*smoothstep(.0,.15,min(hit.y,1.-hit.y));
		value += .12*step(.32,hit.y)*vertical;
		vec2 picture = vec2(.31+seed*.38,.58);
		value -= .32*vertical*panel(wall,picture,vec2(.18,.16));
		value += .19*vertical*panel(wall,picture,vec2(.154,.136));
		vec2 pendant = UV+ray*depth*.52-vec2(.34+seed*.32,.73);
		float shade = (1.-smoothstep(.96,1.04,length(pendant*vec2(9.,15.))))*step(depth*.52,t);
		float bounce = 1.-smoothstep(.0,.52,length(pendant));
		room = vec3(.21,.22,.21)*value;
		glow *= value*(.53+1.25*bounce)+shade*1.9;
	}
	float drape = smoothstep(.22+seed*.18,.4+seed*.08,abs(UV.x-.5));
	float folds = .5+.4*sin(UV.x*61.+seed*18.);
	float rail = min(abs(UV.y-.71),abs(UV.x-.5));
	float frame = smoothstep(.009,.021,rail);
	float blinds = 1.-.35*step(.63,seed)*step(.53,fract(UV.y*9.))*step(.53,UV.y);
	float fresnel = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 ray_sky=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 uv_sky=vec2(atan(ray_sky.x,ray_sky.z)*.159155+.5,acos(clamp(ray_sky.y,-1.,1.))*.31831);
	vec3 sky=(min(textureLod(sky_tex,uv_sky,3.).rgb,vec3(.92))*.41+vec3(.04,.08,.096))*(.38+.62*fresnel)*(1.-evening);
	ALBEDO = mix(room,vec3(.36,.28,.19)*folds,drape)*frame;
	ROUGHNESS = .2;
	SPECULAR = .36;
	EMISSION = (sky + glow*mix(1.,.21+folds*.31,drape)*blinds)*frame;
}
