// Shared atlas finish, evaluated only near the camera on Medium and High.
uniform bool road_detail=false;
uniform sampler2D grain_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain_rough : repeat_enable, filter_linear_mipmap;
void asphalt_finish(vec2 uv,float road_mask,float rain,mat3 view_basis,float dist,inout vec3 normal,inout float roughness,inout vec3 base){
	float closeup=road_mask*(1.-smoothstep(26.,62.,dist));
	if(road_detail && closeup>.001){
		vec2 slope=texture(grain_normal,uv).rg*2.-1.;
		float grain=texture(grain_rough,uv).r;
		float pool=smoothstep(.31,.72,texture(grain_rough,uv*.067).r)*rain;
		float fine=1.-smoothstep(7.,31.,dist);
		normal=normalize(normal+view_basis*vec3(slope.x,0.,-slope.y)*closeup*(.36-.28*pool)*(.42+.58*fine));
		roughness=mix(roughness,clamp(.42+grain*.48-.33*rain-.3*pool,.085+.075*(1.-fine),.94),closeup);
		base*=1.-.18*pool*closeup;
	}
}
