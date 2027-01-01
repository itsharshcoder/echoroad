// World-space rings also work on a river made of large, flat triangles.
uniform vec4 tyre_hits[8];
uniform float wake_time = 0.;
vec3 tyre_wake(vec2 p, float dist) {
	vec3 result=vec3(0.);
	if(dist<42.){
		for(int i=0;i<8;i++){
			vec4 hit=tyre_hits[i];
			float age=wake_time-hit.z;
			if(hit.w>0. && age>=0. && age<.72){
				vec2 delta=p-hit.xy;
				float d=length(delta);
				float phase=d-.09-age*3.7;
				float fade=hit.w*(1.-smoothstep(.06,.72,age));
				float crest=1.-smoothstep(.025,.21,abs(phase));
				float trail=1.-smoothstep(.03,.15,abs(phase+.36));
				result.xy+=delta/max(.01,d)*fade*(crest-trail)*.24;
				result.z+=fade*(crest+.45*trail);
			}
		}
	}
	return result;
}
