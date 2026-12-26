shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 paint : source_color;
uniform float opacity=0.;
void fragment(){
	float edge=1.-abs(dot(NORMAL,VIEW));
	ALBEDO=paint.rgb;
	ALPHA=opacity*(.085+.65*smoothstep(.52,.85,edge));
}