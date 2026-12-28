shader_type sky;

uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform sampler2D alternate : source_color, filter_linear, repeat_enable;
uniform float blend = 0.;
uniform vec3 sun_dir = vec3(0.,.25,-.968);
uniform float dusk;
uniform float cloud;
uniform float dark;

void sky() {
	vec3 sky = texture(panorama, SKY_COORDS).rgb;
	if (blend>.0) sky=mix(sky,texture(alternate,SKY_COORDS).rgb,blend);
	// Tame highlights in the exposures before adding a single light source.
	float glow = max(sky.r,max(sky.g,sky.b));
	sky *= mix(1., 1./(1.+(.38-.18*dark)*glow), smoothstep(.67,2.65,glow));
	float mist = exp(-max(EYEDIR.y,0.)*5.);
	float distance_to_sun = length(EYEDIR - sun_dir);
	vec3 air = mix(vec3(.41,.81,1.1),vec3(1.2,.7,.43),dusk);
	float gray = dot(sky,vec3(.2126,.7152,.0722));
	sky = mix(sky,vec3(gray),.09+cloud*.64);
	sky += (1.-dark)*air*(.115+.198*mist);
	sky = mix(sky, min(sky, vec3(.66,.9,1.15)), mist*.56*(1.-dusk)*(1.-dark));
	sky.g += (1.-dark)*(1.-dusk)*.072;
	vec3 radiance = mix(vec3(1.,.86,.62),vec3(1.,.56,.26),dusk);
	float halo = .19*exp(-distance_to_sun*5.)+.62*exp(-distance_to_sun*24.);
	float disc = 1.-smoothstep(.011,.013,distance_to_sun);
	sky = mix(sky,vec3(.54,.62,.7)*(.64+min(gray,.78)),cloud*.64);
	sky += (1.-dark)*(1.-cloud)*radiance*(halo+disc*8.);
	COLOR = sky;
}
