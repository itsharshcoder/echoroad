
// Hero car paint: clearcoat, metallic flake sparkle, sky and dynamic planar
// reflections, dirt weathering and rain gloss.

uniform vec3 lacquer : source_color = vec3(0.79, 0.04, 0.12);
uniform sampler2D scenery : filter_linear_mipmap, repeat_enable;
uniform bool tinted = false;
uniform bool clubsport = false;
uniform bool fastback = false;
uniform float daylight = 1.0;
uniform float flake_strength = 0.2;
uniform float flake_scale = 64.0;
uniform float reflection_strength = 1.0;
uniform bool use_planar = false;
uniform sampler2D reflection_tex : filter_linear_mipmap, repeat_disable;
uniform mat4 reflection_matrix = mat4(1.0);
uniform float damage = 0.0;
uniform vec4 panels = vec4(1.,0.,0.,0.);
float damaged_zone(vec3 p){
	vec4 ramp=vec4(-p.z,p.z,-p.x*1.9,p.x*1.9);
	return min(1.,dot(smoothstep(vec4(.61),vec4(1.65),ramp),panels));
}
uniform float dirt = 0.0;
uniform float wetness = 0.0;
uniform vec3 sun_dir = vec3(0.35, 0.7, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.8);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

varying vec3 local_pos;
void vertex(){
	local_pos=VERTEX;
	if(damage>0.0 && !tinted){
		float ends=smoothstep(1.34,2.13,abs(VERTEX.z));
		float edge=max(ends,smoothstep(.78,.99,abs(VERTEX.x))*.58);
		float fold=.52+.26*sin(VERTEX.y*24.+VERTEX.x*7.)+.22*cos(VERTEX.z*13.);
		VERTEX.xz*=1.-damage*damaged_zone(VERTEX)*edge*fold*.124*(1.-smoothstep(.52,1.1,VERTEX.y));
	}
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 wv = normalize(CAMERA_POSITION_WORLD - wp);

	// Metallic flakes: small cells that tilt the mirror normal slightly. The
	// smooth normal drives the diffuse look and the reflection lookup so the
	// body stays clean at distance; flakes only add glints in the highlight.
	float footprint=length(fwidth(local_pos))*flake_scale;
	vec3 cell = floor(local_pos * flake_scale);
	float h1 = hash13(cell);
	float h2 = hash13(cell + 1.7);
	vec3 frnd = vec3(h1, h2, hash13(cell + 5.3)) - 0.5;
	float flake_amt = tinted ? 0.0 : flake_strength*(1.-smoothstep(.48,1.6,footprint))*(fastback ? .36 : 1.)*(1.-smoothstep(5.,14.,length(VERTEX)));
	vec3 fwn = normalize(wn + frnd * flake_amt);

	vec3 r = reflect(-wv, wn);
	vec2 sphere = vec2(atan(r.x, r.z) * 0.159155 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31831);
	vec3 sky = textureLod(scenery, sphere, fastback ? 3.45 : 2.).rgb;
	// Smoothly compress the brightest cloud reflections without clipping their hue.
	float peak = max(sky.r,max(sky.g,sky.b));
	sky /= 1.+max(peak-.45,0.)*.82;
	float env = 0.16 + 0.84 * clamp(daylight, 0.0, 1.2);
	vec3 refl = min(sky,vec3(1.6)) * env;

	if (use_planar) {
		// The metallic grains belong under the clear coat. They only affect the glints.
		vec3 rwf = r;
		vec3 hit = wp + rwf * (fastback ? 9. : 3.5);
		vec4 clip = reflection_matrix * vec4(hit, 1.0);
		if (clip.w > 0.0) {
			vec2 puv = clip.xy / clip.w * 0.5 + 0.5;
			if (puv.x > 0.01 && puv.x < 0.99 && puv.y > 0.01 && puv.y < 0.99) {
				vec2 edge=min(puv,1.-puv);
				refl = mix(refl, textureLod(reflection_tex,vec2(puv.x,1.-puv.y),0.).rgb * daylight,smoothstep(.01,.16,min(edge.x,edge.y))*(fastback ? .98 : .91));
			}
		}
	}

	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fres = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
	float gloss = tinted ? 1.04 : .88;
	if (fastback) {
		// Preserve dark silhouettes in the sky reflection rather than adding a white wash.
		gloss = tinted ? 1.11 : 1.0;
		refl = pow(clamp(refl,vec3(0.),vec3(1.16)),vec3(1.18));
	}
	// A low reflection catches the road and a cool band picks up the horizon.
	vec3 ground = vec3(.076,.085,.098) * env;
	refl = mix(ground, refl, smoothstep(-.42,.03,r.y));
	refl *= 1.-.24*smoothstep(.72,1.,r.y);

	vec3 hn = normalize(sun_dir + wv);
	float spec = pow(max(dot(normalize((VIEW_MATRIX * vec4(fwn, 0.0)).xyz), normalize((VIEW_MATRIX * vec4(hn, 0.0)).xyz)), 0.0), tinted ? 220.0 : 160.0);
	float glint = pow(max(dot(reflect(-sun_dir, fwn), wv), 0.0), 48.0) * smoothstep(0.62, 0.95, h1) * (tinted ? 0.1 : 1.0);

	// Stacked candy paint over a darker base. Restore curvature around
	// the rear haunches, with a subtle shift at grazing angles.
	float coat = .48+.25*smoothstep(-.37,.78,wn.y)+.16*pow(1.-ndv,2.);
	vec3 base = lacquer * (tinted ? .39 : coat);
	if (fastback && !tinted) {
		float shoulder = smoothstep(-.48,.54,wn.y);
		vec3 metallic = mix(lacquer,vec3(dot(lacquer,vec3(.25,.65,.1))),.13);
		base = metallic * (.24+.39*shoulder+.09*pow(1.-ndv,3.));
		fres += (.082+.105*pow(1.-ndv,2.))*smoothstep(-.55,.21,r.y);
	}
	if (clubsport && abs(local_pos.x)>.82) {
		// The side graphic follows both door stampings into the rear fender.
		float slope = local_pos.y - .29 - .25*smoothstep(-.55,1.58,local_pos.z);
		float band = 1.-smoothstep(.045,.053,abs(slope));
		float edge = 1.-smoothstep(.007,.012,abs(slope-.079));
		float end = 1.-smoothstep(1.51,1.64,abs(local_pos.z));
		base = mix(base,vec3(.018,.041,.081),band*end);
		base = mix(base,vec3(.98,.58,.13),edge*end);
	}
	if (fastback) {
		vec3 p = local_pos;
		float x = abs(p.x);
		if (tinted) {
			// Door glass gasket, quarter-window divider and heated rear screen.
			float post = 1.-smoothstep(.014,.021,abs(p.z-.694+.29*(p.y-1.)));
			float trim = max(post,1.-smoothstep(.011,.022,p.y-1.-.012*p.z));
			float wire = 1.-smoothstep(.03,.12,abs(fract(p.y*38.)-.5));
			base *= 1.-.88*trim*smoothstep(.56,.74,x);
			base += vec3(.029,.016,.009)*wire*smoothstep(1.2,1.55,p.z);
		} else {
			float band = smoothstep(.843,.916,x)*(1.-smoothstep(.985,1.01,p.y));
			float front = p.z+.782-.113*(p.y-.48);
			float back = p.z-.696+.102*(1.-smoothstep(.3,.49,p.y));
			float bottom = p.y-.302;
			float edge = min(min(front,-back),bottom);
			float aa = max(.001,fwidth(edge)*.66);
			float seam = 1.-smoothstep(.002,.004+aa,abs(edge));
			base *= 1.-.83*band*seam;
			// Graphite twin stripes with a narrow painted gap.
			float upper = smoothstep(.803,.906,p.y)*(1.-smoothstep(2.08,2.19,p.z));
			float stripe = smoothstep(.014,.021,x)*(1.-smoothstep(.183,.188,x));
			float line = 1.-smoothstep(.003,.007,abs(x-.204));
			base = mix(base,vec3(.013,.019,.029),upper*(stripe+.89*line)*.64);
		}
	}
	if (fastback && !tinted && local_pos.z>2.3) {
		vec2 led = abs(vec2(abs(local_pos.x)-.67,local_pos.y-.496));
		float housing = 1.-smoothstep(.002,.008,length(max(led-vec2(.099,.014),vec2(0.))));
		float lens = 1.-smoothstep(.001,.005,length(max(led-vec2(.093,.008),vec2(0.))));
		base = mix(base,mix(vec3(.009),vec3(.44,.012,.009),lens),housing);
	}
	float dn = hash13(floor(local_pos * 1.7) + 3.1);
	float low = 1.0 - smoothstep(0.15, 1.15, local_pos.y);
	float dirt_mask = clamp(dirt, 0.0, 1.0) * smoothstep(0.22, 0.95, dn * 0.6 + low * 0.8);
	base = mix(base, vec3(0.22, 0.18, 0.13) * (0.55 + 0.5 * dn), dirt_mask * 0.72);

	if (damage > .001 && !tinted) {
		float groove = abs(fract((local_pos.y + .056*local_pos.z + .012*sin(local_pos.z*5.))*23.)-.5);
		float worn = (1.-smoothstep(.015,.085,groove))*smoothstep(.32,.85,dn)*low*damage*2.6*damaged_zone(local_pos);
		base = mix(base,vec3(.32,.30,.27),worn);
		dirt_mask = max(dirt_mask,worn);
	}
	float wet = clamp(wetness, 0.0, 1.0);
	ALBEDO = base * mix(1.0, 0.86, wet);
	ROUGHNESS = tinted ? 0.07 : mix(mix(0.175, 0.62, dirt_mask), 0.09, wet * 0.7);
	METALLIC = tinted ? 0.48 : mix(0.66, 0.15, dirt_mask);
	SPECULAR = 0.49;
	CLEARCOAT = tinted ? 0.15 : 0.82;
	CLEARCOAT_ROUGHNESS = 0.076;

	float horizon = exp(-abs(r.y)*8.);
	if (fastback) {
		horizon *= .18;
		ROUGHNESS = tinted ? .105 : mix(.194,.37,dirt_mask);
		METALLIC = tinted ? .44 : .54;
		CLEARCOAT_ROUGHNESS = .073;
		CLEARCOAT = tinted ? .11 : .62;
		SPECULAR = tinted ? .41 : .34;
	}
	vec3 bounce = base*(.04+.067*max(0.,wn.y))*(.3+.7*daylight);
	// Darker lower panels pick up occlusion from the sill and road.
	float sill = smoothstep(.11,.62,local_pos.y);
	float arch=length(vec2(abs(local_pos.z)-1.37,local_pos.y-.36));
	float recess=(1.-smoothstep(.35,.59,arch))*smoothstep(.53,.85,abs(local_pos.x));
	AO = mix(.39,1.,sill)*(1.-.36*recess);
	AO_LIGHT_AFFECT = .24;
#ifdef CABIN
	ALPHA = clamp(.66+.38*fres+.15*wet, .66, .97);
	if (fastback) ALPHA = max(ALPHA,.79+.17*(1.-smoothstep(.014,.021,abs(local_pos.z-.694+.29*(local_pos.y-1.)))));
#endif
	EMISSION = bounce + refl * (fres+(tinted ? .11 : .052)+.112*horizon) * gloss * reflection_strength
		+ sun_color * (spec * 0.14 + glint * flake_amt * 0.7) * clamp(daylight, 0.0, 1.2) * (tinted ? 0.9 : 1.0);
}
