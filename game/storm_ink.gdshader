shader_type spatial;
// 펜선: 부풀린 껍데기의 안쪽. 화면에서 두께가 거의 같고, 끝과 빛 쪽은 가늘어진다.
render_mode unshaded, cull_front, shadows_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float bold=1.;
uniform float dim=0.;
uniform float blank=0.;
uniform vec4 tint=vec4(0.);
varying flat float skip;
void vertex(){
	skip=step(COLOR.g,.004);
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	float w=clamp(-v.z*.0017,.0028,.03)*COLOR.g*bold;
	vec3 d=normalize(mat3(MODELVIEW_MATRIX)*TANGENT);
	w*=mix(1.12,.72,smoothstep(-.4,.8,dot(normalize(mat3(MODEL_MATRIX)*TANGENT),normalize(vec3(-.35,.85,.4)))));
	v.xyz+=d*w;
	v.z-=w*.6;
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	if(skip>.5) discard;
	vec3 c=texture(paint,UV).rgb;
	vec3 o=mix(vec3(.010,.007,.022),c*c*.20,.45);
	o=mix(o,tint.rgb,tint.a)*(1.-dim);
	ALBEDO=mix(o,vec3(1.),blank);
}
