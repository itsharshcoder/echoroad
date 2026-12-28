shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Rasterise only the visible body. Estimate exposure from this same
// point on the moving car in the previous camera's projection.
uniform sampler2D frame : hint_screen_texture, filter_linear;
uniform mat4 previous;
uniform float strength=0.;
varying vec4 last_clip;
varying vec4 now_clip;
void vertex(){
	last_clip=previous*vec4(VERTEX,1.);
	now_clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	vec2 speed=(now_clip.xy/max(now_clip.w,.01)-last_clip.xy/max(last_clip.w,.01))*.5;
	float pixels=length(speed*vec2(textureSize(frame,0)));
	vec2 tap=speed*min(1.,14./max(pixels,1.))*.125;
	vec3 sum=textureLod(frame,SCREEN_UV,0.).rgb;
	for(int i=1;i<=2;i++){
		sum+=textureLod(frame,SCREEN_UV+tap*float(i),0.).rgb;
		sum+=textureLod(frame,SCREEN_UV-tap*float(i),0.).rgb;
	}
	ALBEDO=sum*.2;
	ALPHA=.85*strength*smoothstep(1.25,5.,pixels)*(1.-smoothstep(65.,120.,pixels));
}
