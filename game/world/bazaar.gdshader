shader_type spatial;
render_mode cull_disabled;
// Per-vertex finish codes keep a whole shop row in one surface.
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sky_tex : filter_linear_mipmap, repeat_enable;
uniform float evening;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec3 local;
varying vec3 face;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	face=abs(NORMAL);
	if(abs(COLOR.a-.5)<.035){
		float gust=sin(TIME*.76-dot(place.xz,vec2(.056,.028)));
		VERTEX.y+=UV.y*(.046*gust+.021*sin(TIME*4.1+place.x+place.z));
	}
}
float hash(vec2 p){return fract(sin(dot(p,vec2(31.81,71.21)))*1731.01);}
void fragment(){
	float kind=floor(COLOR.a*10.+.5);
	vec2 wall=vec2(face.x>face.z?local.z:local.x,local.y);
	if(face.y>.7) wall=local.xz;
	vec3 base=COLOR.rgb;
	float seed=hash(floor((MODEL_MATRIX*vec4(0.,0.,0.,1.)).xz)+vec2(floor(wall.x*.31),floor(local.y/3.32)));
	float grime=texture(plaster,wall*.29).g;
	float cracks=texture(plaster,wall*.071).r;
	float v=fract((local.y-.66)/3.32);
	float occlusion=.65+.35*smoothstep(-.3,1.4,local.y);
	vec3 lit=vec3(0.);
	float rough=.76;
	if(kind==1. || kind==2.){
		if(kind==2.)base*=texture(brick,wall*vec2(.24,.31)).rgb*1.72;
		else base*=.46+grime*.64+cracks*.34;
		occlusion*=.74+.26*smoothstep(.0,.23,1.-v);
		rough=.59+grime*.38;
		vec2 grit=texture(relief,wall*.32).xy-.5;
		NORMAL=normalize(NORMAL+vec3(grit*.28,0.));
	}else if(kind==3. || kind==8.){
		vec3 bounce=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec2 coord=vec2(atan(bounce.x,bounce.z)*.159155+.5,acos(clamp(bounce.y,-1.,1.))*.31831);
		vec3 sky=min(textureLod(sky_tex,coord,3.).rgb,vec3(1.));
		float curtain=sin((wall.x+.18*VIEW.x)*22.)*.065+.53;
		float open=smoothstep(.36,.53,seed);
		float lit_room=mix(.055,.74,open)*evening;
		base*=.45+.31*curtain;
		lit=sky*(.14+.38*pow(1.-abs(dot(VIEW,NORMAL)),2.))*(1.-evening);
		lit+=mix(vec3(1.,.64,.31),vec3(.57,.75,.95),step(.82,seed))*lit_room*curtain*(.64+.36*v);
		if(local.y<3.05){
			vec2 inside=vec2(wall.x,local.y)+VIEW.xy*.54;
			vec2 cell=fract(inside*vec2(4.,1.93));
			float stock=hash(floor(inside*vec2(4.,1.93)));
			float boxes=step(.13,cell.x)*step(.09,cell.y)*step(cell.y,.43+.49*stock);
			vec3 product=mix(vec3(.62,.22,.095),vec3(.84,.72,.42),stock);
			vec3 room=mix(vec3(.097,.07,.053),product,boxes*.66);
			room*=smoothstep(.08,.36,cell.y)*.55+.45;
			if(seed<.38){
				float fold=sin(inside.x*23.)*.07+sin(inside.x*37.)*.05;
				room=mix(vec3(.12,.16,.165),vec3(.54,.28,.17),seed*2.4)+fold;
			}else if(seed<.70){
				vec2 pane=fract(inside*vec2(.95,.56));
				float lamp=1.-smoothstep(.02,.14,length(pane-vec2(.5,.86)));
				float frame=step(.035,pane.x)*step(.06,pane.y);
				room=vec3(.39,.26,.16)*(.6+.4*pane.y)*frame+lamp*vec3(1.,.67,.33);
			}
			if(kind==8.)room=vec3(.097,.073,.049)*(.55+UV.y);
			lit=sky*(.12+.34*pow(max(0.,1.-abs(dot(VIEW,NORMAL))),2.))+room*(.25+.63*evening)*(.53+.47*seed);
		}
		rough=.18;
	}else if(kind==4.){
		lit=base*(.09+evening*1.9);
	}else if(kind==5.){
		base*=.71+.28*step(.22,fract(wall.x*1.85));
		base*=.63+.38*grime;
	}else if(kind==6.){
		base*=.77+.21*sin(wall.y*59.);
		rough=.46;
	}else if(kind==7.){
		vec2 q=(UV-.5)*2.;
		float r=length(q);
		if(r>1.)discard;
		float dial=step(.88,r)+step(.67,r)*step(.93,cos(12.*atan(q.x,q.y)));
		float hand=step(abs(q.x+q.y*1.3),.052)*step(q.x,0.)*step(r,.52);
		hand+=step(abs(q.y-q.x*.49),.046)*step(0.,q.x)*step(r,.71);
		base=mix(vec3(1.,.91,.69),vec3(.07,.055,.05),clamp(hand+dial,0.,1.));
		lit=base*(.26+evening*.85);
	}
	ALBEDO=base*occlusion;
	ROUGHNESS=rough;
	AO=occlusion;
	EMISSION=lit;
}
