shader_type spatial;
// 바깥 먹선: 조금 부풀린 껍데기의 안쪽만 그린다.
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled;
uniform float bold = 1.0;
uniform float clean = 0.0;          // 1이면 먹물 몸은 그리지 않는다
uniform vec4 tone : source_color = vec4(0.13, 0.07, 0.10, 1.0);
void vertex(){
	if(clean > 0.5 && COLOR.g > 0.5){ VERTEX = vec3(0.0); }
	vec4 v = MODELVIEW_MATRIX*vec4(VERTEX, 1.0); float d = -v.z;
	float w = clamp(d*0.0019, 0.0055, 0.075)*bold*COLOR.r;
	v.xyz += normalize(mat3(MODELVIEW_MATRIX)*NORMAL)*w; POSITION = PROJECTION_MATRIX*v;
}
void fragment(){ ALBEDO = tone.rgb; }
