shader_type spatial;
render_mode cull_disabled;
// Photoscanned PBR surface: triplanar mapping, steep parallax occlusion,
// vertex tint, weathering, rain wetness, wind sway for cloth and translucency.

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform bool use_normal = false;
uniform bool use_pom = false;
uniform bool compact_surface = false;
uniform bool use_uv = false;
uniform float tile = 0.5;
uniform float pom_depth = 0.035;
uniform float pom_steps = 8.0;
uniform float normal_strength = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float roughness_mul = 1.0;
uniform float metalness = 0.0;
uniform float wetness = 0.0;
uniform float weathering = 0.35;
uniform float dirt_base = 0.3;
uniform vec3 dirt_color : source_color = vec3(0.11, 0.09, 0.07);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float sway = 0.0;
uniform float translucency = 0.0;
uniform float specular = 0.5;

uniform bool mirror_active = false;
uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
uniform mat4 mirror_matrix;
uniform bool roadway = false;
uniform float residual_water = 0.;

float grain(vec2 p) {
	vec3 h = fract(p.xyx * vec3(.1031,.103,.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float value_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),
		mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y);
}
vec2 raindrop(vec2 p,float seconds){
	float offset=grain(floor(p));
	vec2 q=fract(p)-.5;
	float age=fract(seconds*1.46+offset);
	float r=length(q);
	return q/max(.001,r)*sin((r-age*.42)*59.)*(1.-smoothstep(.0,.13,abs(r-age*.42)))
		*(1.-age)*(1.-smoothstep(.32,.49,r));
}

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float w = UV.y * UV.y;
		float ph = wp.x * 0.35 + wp.z * 0.27;
		wp.x += (sin(TIME * 2.1 + ph) + 0.5 * sin(TIME * 4.3 + ph * 1.7)) * sway * w;
		wp.y += (cos(TIME * 1.7 + ph) - 0.4) * sway * 0.35 * w;
		wp.z += sin(TIME * 2.6 + ph * 1.3) * sway * 0.5 * w;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	wpos = wp;
	wnrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float height_at(vec2 uv) {
	return 1.0 - texture(height_tex, uv).r;
}

void fragment() {
	vec3 gn = normalize(wnrm);
	vec3 an = abs(gn);
	float metres = length(CAMERA_POSITION_WORLD - wpos);
	vec3 vdir = (CAMERA_POSITION_WORLD - wpos) / max(.001,metres);
	vec3 bw = an*an;
	bw *= bw;
	float bwsum = max(bw.x + bw.y + bw.z, 0.0001);
	bw /= bwsum;

	vec2 ux = wpos.zy * tile;
	vec2 uy = wpos.xz * tile;
	vec2 uz = wpos.xy * tile;
	if (use_uv) {
		ux = UV;
		uy = UV;
		uz = UV;
		bw = vec3(1.0, 0.0, 0.0);
	}

	// Steep parallax occlusion along the dominant projection axis.
	vec2 delta = vec2(0.0);
	float relief_fade = 1.-smoothstep(7.,23.,metres);
	if (use_pom && !compact_surface && relief_fade>.001) {
		vec2 vproj;
		vec2 base;
		if (an.x >= an.y && an.x >= an.z) {
			vproj = -vec2(vdir.z, vdir.y) / max(an.x, 0.3);
			base = ux;
		} else if (an.y >= an.z) {
			vproj = -vec2(vdir.x, vdir.z) / max(an.y, 0.3);
			base = uy;
		} else {
			vproj = -vec2(vdir.x, vdir.y) / max(an.z, 0.3);
			base = uz;
		}
		float layers = clamp(pom_steps, 1.0, 12.0);
		vec2 step_uv = vproj * pom_depth * relief_fade / layers;
		float cur = 0.0;
		vec2 duv = base;
		float h = height_at(duv);
		for (int i = 0; i < 12; i++) {
			if (float(i) >= layers || cur >= h) {
				break;
			}
			duv -= step_uv;
			h = height_at(duv);
			cur += 1.0 / layers;
		}
		delta = duv - base;
	}

	vec3 alb;
	float rough;
	float ao;
	vec3 wn = gn;
	// Axis-aligned and nearly flat walls share the single-projection path.
	// Curved features retain full triplanar blending at silhouette changes.
	bool cheap=compact_surface && metres>14.;
	bool planar=cheap || roadway || use_uv || max(bw.x,max(bw.y,bw.z))>.999;
	if (planar) {
		bool face_x=bw.x>=max(bw.y,bw.z) && !use_uv && !roadway;
		bool face_z=bw.z>bw.x && bw.z>=bw.y && !use_uv && !roadway;
		vec2 coord = (face_x?ux:(face_z?uz:uy)) + delta;
		alb = texture(albedo_tex,coord).rgb;
		rough = texture(rough_tex,coord).r;
		ao = texture(ao_tex,coord).r;
		if (use_normal && !cheap) {
			vec2 n = texture(normal_tex,coord).xy * 2. - 1.;
			vec3 offset = vec3(n.x,0.,n.y);
			if(face_x)offset=vec3(0.,n.y,n.x);
			if(face_z)offset=vec3(n,0.);
			if (use_uv) offset = mat3(INV_VIEW_MATRIX)*(TANGENT*n.x+BINORMAL*n.y);
			wn = normalize(gn + offset * normal_strength);
		}
	} else {
		alb = texture(albedo_tex, ux + delta).rgb * bw.x + texture(albedo_tex, uy + delta).rgb * bw.y + texture(albedo_tex, uz + delta).rgb * bw.z;
		rough = texture(rough_tex, ux + delta).r * bw.x + texture(rough_tex, uy + delta).r * bw.y + texture(rough_tex, uz + delta).r * bw.z;
		ao = texture(ao_tex, ux + delta).r * bw.x + texture(ao_tex, uy + delta).r * bw.y + texture(ao_tex, uz + delta).r * bw.z;
	}
	if (use_normal && !planar) {
		vec3 nx = texture(normal_tex, ux + delta).xyz * 2.0 - 1.0;
		vec3 ny = texture(normal_tex, uy + delta).xyz * 2.0 - 1.0;
		vec3 nz = texture(normal_tex, uz + delta).xyz * 2.0 - 1.0;
		wn = normalize(gn
			+ vec3(0.0, nx.y, nx.x) * bw.x * normal_strength
			+ vec3(ny.x, 0.0, ny.y) * bw.y * normal_strength
			+ vec3(nz.x, nz.y, 0.0) * bw.z * normal_strength);
	}

	// Avoid high-frequency normal sparkle where a pixel spans many texels.
	float far_mix = smoothstep(8.,48.,metres);
	wn = normalize(mix(wn,gn,far_mix*.78));
	vec3 col = alb * tint * COLOR.rgb;
	float r = clamp(rough * roughness_mul, 0.04, 1.0);

	// Weathering: dirt, grime and faded sun-bleached variation.
	// On vertical faces the floor projection is constant in height. Use
	// wall coordinates for downward streaks instead of repeating stripes.
	vec2 weather_uv=mix(ux,uz,step(an.x,an.z))*vec2(.28,.071);
	weather_uv=mix(weather_uv,uy*.19,smoothstep(.32,.82,an.y));
	float noise = cheap ? ao : texture(ao_tex, weather_uv + vec2(0.17, 0.41)).r;
	float grime = clamp(weathering, 0.0, 1.0) * (1.0 - smoothstep(0.0, dirt_base + 0.5, wpos.y - 0.2)) * (0.45 + 0.55 * noise);
	float streaks = smoothstep(0.62, 0.9, noise) * clamp(weathering, 0.0, 1.0) * 0.25;
	float dm = clamp(grime + streaks, 0.0, 0.85);
	col = mix(col, dirt_color * (0.55 + col * 1.2), dm * 0.7);
	r = mix(r, 0.94, dm * 0.6);

	// Wet pores preserve the roughness map. Only connected pools become mirrors.
	float wet = clamp(wetness, 0., 1.);
	float pool = 0.;
	if (wet>.001 || residual_water>.001) {
		float relief = value_noise(wpos.xz*.47)*.57+value_noise(wpos.xz*1.58)*.27+noise*.16;
		pool = smoothstep(.43,.73,relief) * smoothstep(.72,.98,gn.y);
		float drops = wet;
		if (residual_water>.001) {
			// Sheltered shallow pools remain in depressions after the sky clears.
			float basin = .55*value_noise(wpos.xz*vec2(.21,.416))
				+.32*relief+.13*value_noise(wpos.xz*4.2);
			float edge = smoothstep(.553,.654,basin);
			wet = max(wet,residual_water*(.072+.918*edge));
			pool = max(pool,edge);
		}
		col *= mix(1.,.7-.17*pool,wet);
		r = mix(r,.27-.173*pool,wet*(.52+.48*pool));
		if (mirror_active) {
			vec4 clip = mirror_matrix*vec4(wpos,1.);
			vec2 uv = clip.xy/max(.001,clip.w)*vec2(.5,-.5)+.5;
			vec2 rim = min(uv,1.-uv);
			float fade = smoothstep(.005,.065,min(rim.x,rim.y))*(1.-far_mix);
			vec2 drips = drops*(raindrop(wpos.xz*1.81,TIME)+raindrop(wpos.zx*2.39+.37,TIME*1.2));
			wn = normalize(mix(wn,gn,pool*wet*.82)+vec3(drips.x,0.,drips.y)*.049*pool*fade);
			vec2 warp = (wn.xz-gn.xz)*.047 + drips*.003;
			vec3 scene = texture(mirror_tex,uv+warp).rgb;
			float fresnel = pow(1.-clamp(dot(gn,vdir),0.,1.),3.);
			float strength = (.057+.54*pool)*(.51+.49*fresnel)*wet*fade;
			col *= 1.-strength*.61;
			EMISSION = scene*strength*mix(1.,.88,residual_water);
		}
	}
	if (roadway) {
		float erosion = value_noise(wpos.xz*.32);
		float patch = smoothstep(.29,.77,erosion);
		vec2 cut = mat2(vec2(.82,.57),vec2(-.57,.82))*uy*.716;
		vec3 aggregate = texture(albedo_tex,cut).rgb*tint*COLOR.rgb;
		col *= mix(vec3(1.),clamp(aggregate/max(alb*tint*COLOR.rgb,vec3(.035)),vec3(.36),vec3(1.5)),patch*.74);
		col *= .79+.25*value_noise(wpos.xz*.116);
		// Fine fissures only in worn asphalt, fading before they alias.
		float gap = abs(value_noise(wpos.xz*1.15+erosion*.67)+.08*value_noise(wpos.xz*8.)-.56);
		float crack=(1.-smoothstep(.005,.029,gap))*smoothstep(.53,.72,erosion)*(1.-far_mix);
		col *= 1.-crack*.64*(1.-pool*wet);
	}

	ALBEDO = col;
	ROUGHNESS = r;
	METALLIC = metalness;
	SPECULAR = specular;
	AO = clamp(mix(ao,ao*ao,.36) * COLOR.a*(1.-.19*grime), .15, 1.0);
	AO_LIGHT_AFFECT = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	if (emission_energy > 0.0) {
		EMISSION = emission_color * COLOR.rgb * emission_energy;
	}
	if (translucency > 0.0) {
		BACKLIGHT = col * translucency;
	}
}
