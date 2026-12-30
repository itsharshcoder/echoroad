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
uniform vec2 ridge_offset=vec2(0.);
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
	if(foothills>.01 && EYEDIR.y<.31 && EYEDIR.y>-.14){
		float facing=max(0.,dot(EYEDIR,sun_dir));
		vec3 vapor=mix(vec3(.49,.61,.71),vec3(.86,.58,.37),dusk*facing);
		vapor=mix(vapor,vec3(.063,.104,.169),dark);
		for(int k=0;k<3;k++){
			float j=float(k);
			// Project each contour to its own distant cylindrical layer.
			// A lateral camera move shifts the nearest ridges fastest.
			float range_m=mix(29500.,9700.,j*.5);
			vec2 projected=EYEDIR.xz+ridge_offset/range_m;
			float a=atan(projected.x,projected.y)+j*2.4;
			float height=(.18-.041*j+.041*sin(a*6.)+.03*sin(13.*a)+.013*sin(a*37.)+.007*sin(a*95.)+.002*sin(a*213.))
				*clamp(1.26-.26*length(projected),.78,1.11);
			float mask=1.-smoothstep(height-.003,height+.003,EYEDIR.y);
			float ravine=sin(37.*a+EYEDIR.y*17.)+.43*cos(119.*a+EYEDIR.y*41.);
			float sun_side=dot(vec2(EYEDIR.z,-EYEDIR.x),sun_dir.xz);
			float slope=clamp(.48+.47*ravine*sun_side-.27*facing,0.,1.);
			vec3 stone=mix(vec3(.43,.49,.57),vec3(.108,.226,.212),j*.45)*(.82+.23*slope);
			stone+=radiance*.104*slope*(1.-cloud);
			stone=mix(stone,vec3(.032,.061,.103),dark);
			float basin=1.-smoothstep(.0,.16,EYEDIR.y);
			float scatter=.13+.22*(1.-j*.5)+.21*cloud+.23*basin+.15*facing*facing;
			stone=mix(stone,vapor,clamp(scatter,.0,.85));
			if(dark>.01){
				float town=.5+.25*cos(a*21.+EYEDIR.y*54.)+.25*sin(a*9.-EYEDIR.y*38.);
				float light=fract(sin(dot(floor(vec2(a*291.,EYEDIR.y*264.)),vec2(71.,91.)))*4316.);
				float windows=step(1.-.043*smoothstep(.52,.92,town),light);
				stone+=windows*dark*vec3(.5,.31,.16)*smoothstep(.0,.018,height-EYEDIR.y);
			}
			sky=mix(sky,stone,foothills*mask*(.68+j*.12)*smoothstep(-.14,-.035,EYEDIR.y));
		}
	}
	COLOR = sky;
}
