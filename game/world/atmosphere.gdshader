shader_type sky;

uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform sampler2D alternate : source_color, filter_linear, repeat_enable;
uniform float blend = 0.;
uniform vec3 sun_dir = vec3(0.,.25,-.968);
uniform float dusk;
uniform float cloud;
uniform float wind_phase = 0.;
uniform float dark;
uniform float foothills;
uniform sampler2D night_sky : source_color, filter_linear, repeat_enable;

void sky() {
	// Offset only high clouds so the photographed horizon and stars stay fixed.
	vec2 sky_uv=SKY_COORDS;
	sky_uv.x+=wind_phase*smoothstep(.02,.32,EYEDIR.y);
	vec3 sky = texture(panorama, sky_uv).rgb;
	if (blend>.0) sky=mix(sky,texture(alternate,sky_uv).rgb,blend);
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
	sky.g += (1.-dark)*(1.-dusk)*.033;
	vec3 radiance = mix(vec3(1.,.86,.62),vec3(1.,.56,.26),dusk);
	float halo = .19*exp(-distance_to_sun*5.)+.62*exp(-distance_to_sun*24.);
	float disc = 1.-smoothstep(.011,.013,distance_to_sun);
	sky = mix(sky,vec3(.54,.62,.7)*(.64+min(gray,.78)),cloud*.64);
	sky += (1.-dark)*(1.-cloud)*radiance*(halo+disc*8.);
	if(dark>.001){
		vec3 stars=texture(night_sky,SKY_COORDS).rgb;
		float alt=clamp(EYEDIR.y,0.,1.);
		vec3 blue=mix(vec3(.142,.198,.287),vec3(.012,.028,.078),smoothstep(-.09,.55,alt));
		float moon=length(EYEDIR-normalize(vec3(.49,.38,-.75)));
		vec3 lunar=vec3(.74,.83,1.)*(.21*exp(-moon*8.)+.23*exp(-moon*35.)+1.9*(1.-smoothstep(.017,.019,moon)));
		vec3 detail=min(stars*.16,vec3(.39))*smoothstep(.02,.26,alt);
		sky=mix(sky,blue+(detail+lunar)*(1.-.93*cloud),smoothstep(0.,1.,dark));
	}
	if(foothills>.01 && EYEDIR.y<.28){
		float t=atan(EYEDIR.x,EYEDIR.z);
		for(int k=0;k<3;k++){
			float j=float(k);
			float a=t+j*2.4;
			float height=.18-.041*j+.041*sin(a*6.)+.03*sin(13.*a)+.013*sin(a*37.)+.007*sin(a*95.)+.002*sin(a*213.);
			float mask=1.-smoothstep(height-.003,height+.003,EYEDIR.y);
			float slope=.5+.25*sin(37.*a+EYEDIR.y*17.)+.12*cos(119.*a+EYEDIR.y*41.);
			vec3 stone=mix(vec3(.48,.56,.63),vec3(.17,.285,.293),j*.45)*(.8+.25*slope);
			stone=mix(stone,vec3(.032,.061,.103),dark);
			stone=mix(stone,sky,.36*clamp(1.-EYEDIR.y*3.,.12,.75));
			if(dark>.01){
				float town=.5+.25*cos(a*21.+EYEDIR.y*54.)+.25*sin(a*9.-EYEDIR.y*38.);
				float light=fract(sin(dot(floor(vec2(a*291.,EYEDIR.y*264.)),vec2(71.,91.)))*4316.);
				float windows=step(1.-.043*smoothstep(.52,.92,town),light);
				stone+=windows*dark*vec3(.5,.31,.16)*smoothstep(.0,.018,height-EYEDIR.y);
			}
			sky=mix(sky,stone,foothills*mask*(.58+j*.16));
		}
	}
	COLOR = sky;
}
