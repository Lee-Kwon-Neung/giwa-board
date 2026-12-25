shader_type spatial;
// 손그림 효과: 늘 카메라를 보는 그림. INSTANCE_CUSTOM.x 칸 번호, y 돌린 각도.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D art : filter_linear_mipmap;
void vertex(){
	float s = length(MODEL_MATRIX[0].xyz); float a = INSTANCE_CUSTOM.y; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)))*VERTEX.xy*s;
	vec4 v = VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz, 1.0); v.xy += q; v.xyz -= normalize(v.xyz)*min(0.3, s*0.3); POSITION = PROJECTION_MATRIX*v;
	float c = floor(INSTANCE_CUSTOM.x+0.5); UV = (vec2(mod(c, 8.0), floor(c/8.0))+UV*0.98+0.01)/vec2(8.0, 4.0);
}
void fragment(){ vec4 t = texture(art, UV); ALBEDO = t.rgb*mix(vec3(1.0), COLOR.rgb, smoothstep(0.35, 0.75, t.g)); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.45; }
