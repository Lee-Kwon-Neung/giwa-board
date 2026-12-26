shader_type spatial;
// 바깥 먹선: 조금 부풀린 껍데기의 안쪽만 그린다.
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled;
uniform float stroke=1.0;
uniform float bold = 1.0;
uniform float calli = 0.0;          // 인물: 빛 쪽은 가늘고 그늘 쪽은 굵은 펜선
uniform vec3 far_tone = vec3(0.6, 0.7, 0.8);
varying float away;
uniform float clean = 0.0;          // 1이면 먹물 몸은 그리지 않는다
uniform vec4 tone : source_color = vec4(0.115, 0.128, 0.235, 1.0);
uniform bool use_cel=false;
varying float hidden_part;
void vertex(){
	hidden_part=float(use_cel && COLOR.b>.5);

	if(clean > 0.5 && COLOR.g > 0.5){ VERTEX = vec3(0.0); }
	vec4 v = MODELVIEW_MATRIX*vec4(VERTEX, 1.0); float d = -v.z; away = d;
	float w = clamp(d*0.0019, 0.0055, 0.075)*stroke*bold*COLOR.r; vec3 wn = normalize(mat3(MODEL_MATRIX)*NORMAL); w *= mix(1.0, 0.50+1.25*(1.0-smoothstep(-0.75, 0.55, dot(wn, normalize(vec3(-0.35,0.85,0.40))))), calli);
	w*=mix(.64*(1.-.92*smoothstep(9.,45.,d)),.89,calli);
	v.xyz += normalize(mat3(MODELVIEW_MATRIX)*NORMAL)*w; POSITION = PROJECTION_MATRIX*v;
}
void fragment(){
	if(hidden_part>.5) discard;
 ALBEDO = mix(mix(tone.rgb,vec3(.32,.32,.44),.49*(1.-calli)), far_tone, (1.0-calli)*.93*smoothstep(8., 60., away)); }
