shader_type spatial;
// 바깥 먹선: 조금 부풀린 껍데기의 안쪽만 그린다.
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled;
uniform float bold = 1.0;
uniform vec4 tone : source_color = vec4(0.07, 0.045, 0.13, 1.0);
void vertex(){
	vec4 v = MODELVIEW_MATRIX*vec4(VERTEX, 1.0); float d = -v.z;
	float w = clamp(d*0.0030, 0.010, 0.11)*bold*COLOR.r;
	v.xyz += normalize(mat3(MODELVIEW_MATRIX)*NORMAL)*w; POSITION = PROJECTION_MATRIX*v;
}
void fragment(){ ALBEDO = tone.rgb; }
