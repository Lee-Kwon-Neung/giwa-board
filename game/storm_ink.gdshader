shader_type spatial;
// 펜선: 부풀린 껍데기의 안쪽. 화면에서 두께가 거의 같고, 끝과 빛 쪽은 가늘어진다.
render_mode unshaded, cull_front, shadows_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float bold=1.;
uniform float dim=0.;
uniform float blank=0.;
uniform float clean=0.;
uniform vec4 tint=vec4(0.);
varying flat float skip;
// 헐렁한 천이 바람을 받는다: COLOR.a가 클수록 많이 나부낀다. gust는 세상 좌표의 바람.
uniform vec3 gust=vec3(0.);
vec3 cloth(vec3 v, vec3 out_, mat4 m, float loose, float time){
	float g=length(gust);
	if(loose<.01 || g<.01) return v;
	float t=floor(time*24.)/24.;
	vec3 to=transpose(mat3(m))*gust;
	float wave=sin(v.y*17.+v.z*9.-t*21.)*.6+sin(v.y*31.-v.x*13.-t*34.)*.4;
	float side=smoothstep(-.35,.8,dot(out_,normalize(to)));   // 바람 아래쪽이 부풀고 위쪽은 몸에 붙는다
	return v+to*loose*(.030+.022*wave)*(.25+side)+out_*loose*g*(.011*wave+.016*side-.004);
}
void vertex(){
	if(COLOR.r<.02) VERTEX=cloth(VERTEX,normalize(TANGENT),MODEL_MATRIX,COLOR.a,TIME);
	skip=max(step(COLOR.g,.004),step(.5,clean)*step(COLOR.a,.5));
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
