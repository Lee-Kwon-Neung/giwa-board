shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
	float d=length(UV-.5)*2.;
	ALBEDO=vec3(.18,.14,.30);
	ALPHA=.31*(1.-smoothstep(.22,1.,d));
}
