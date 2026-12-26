shader_type spatial;
// 애니메이션 셀화. 색은 그림에서, 그림자는 둥글게 고른 방향에서 딱 두 단계로 나온다.
// COLOR: r 재질(0 천 1 살 2 머리카락 3 얼굴의 선과 눈 4 쇠 5 빛 6 털) g 먹선 b 윤기 자리 a 목 아래 그늘
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 sun=vec3(-.48,.74,.48);
uniform float lamp=0.;
uniform vec3 wash=vec3(1.);        // 낮, 노을, 밤의 빛깔
uniform float shaded=0.;
uniform float dim=0.;
uniform float flash=0.;
uniform vec4 tint=vec4(0.);
uniform float blank=0.;
uniform float hue=0.;
uniform float stain=0.;            // 몬스터: 검은 신호에 물든 정도(COLOR.a가 1인 원래 물건에만)
uniform vec2 fracture=vec2(0.);    // 다친 정도, 방금 맞은 세기
uniform float clean=0.;            // 1이면 원래 물건만 남긴다
uniform vec4 rim=vec4(0.);
uniform vec3 rim_at=vec3(0.);
uniform vec3 back_to=vec3(0.,1.,0.);
uniform vec3 back_c=vec3(0.);
varying vec3 wp;
varying vec3 wn;
varying flat float kind;
varying vec3 op;
varying float own;
float hash(vec3 p){ p=fract(p*.3183+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float noise(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z); }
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
	if(COLOR.r<.02) VERTEX=cloth(VERTEX,normalize(TANGENT),MODEL_MATRIX,COLOR.a,TIME); wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=mat3(MODEL_MATRIX)*NORMAL; op=VERTEX; own=COLOR.a; if(clean>.5 && COLOR.a<.5) VERTEX=vec3(0.); kind=floor(COLOR.r*32.+.5); }
void fragment(){
	vec4 t=texture(paint,UV);
	int k=int(kind+.5);
	if((k==3 || k==7) && t.a<.5) discard;
	vec3 c=t.rgb;
	vec3 n=normalize(wn);
	vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	float fold=(k==3||k==7)?0.:(t.a-.5)*2.;
	// 해가 뒤에 있어도 얼굴이 통째로 어두워지지 않게 빛을 카메라 쪽으로 조금 당긴다.
	vec3 l=normalize(normalize(sun)+eye*.85);
	float key=dot(n,l)+fold;
	float aa=fwidth(key)*.75+.004;
	float edge_at=k==1?-.22:(k==2?-.06:-.05);
	float lit=smoothstep(edge_at-aa,edge_at+aa,key);
	vec3 dark=k==1?c*vec3(.90,.70,.68):(k==4?c*vec3(.74,.52,.42):mix(c*c*vec3(1.,.86,1.05),c*vec3(.80,.72,.88),.62));
	if(k==6 || k==7) dark=c*vec3(.70,.70,.90);
	vec3 o=mix(dark,c,lit);
	float facing=clamp(dot(n,eye),0.,1.);
	if(k==2){ // 머리카락의 윤기: 보는 쪽을 따라 도는 톱니 띠
		float h=COLOR.b+.07*eye.y;
		float aw=fwidth(h)+.002;
		float band=smoothstep(.50-aw,.50+aw,h)*(1.-smoothstep(.565-aw,.565+aw,h));
		o=mix(o,min(c*1.35+vec3(.13,.17,.30),vec3(1.)),band*lit*step(.35,facing));
	}
	if(k==4){
		float g=fract(n.y*.9+n.x*.35+eye.x*.5);
		o=mix(o,vec3(1.,.97,.74),step(.80,g)*lit*.85);
	}
	if(k==5) o=c*1.08;
	if(k==3) o=c;
	if(own>.9 && stain>.01){
		// 물건 아래쪽부터 먹물이 스며들고, 번진 가장자리는 붉게 빛난다.
		float a=noise(op*5.)*.65+noise(op*13.)*.35+op.y*.05;
		float lim=stain*.56;
		vec3 inky=mix(vec3(.165,.11,.40),vec3(.275,.21,.612),lit);
		o=mix(o,inky,step(a,lim));
		o=mix(o,vec3(1.,.31,.68),step(lim,a)*step(a,lim+.018));
	}
	if(fracture.x>.02){
		float w=abs(noise(op*4.+7.)-.5);
		float crack=step(w,.004+.026*fracture.x)*step(noise(op*2.3+3.),.25+fracture.x*.55);
		o=mix(o,mix(vec3(1.,.55,.25),vec3(1.),fracture.y),crack);
	}
	// 전체가 그늘에 들거나 밤이 되면 색조만 바뀐다.
	o*=wash*mix(vec3(1.),vec3(.74,.79,.99),max(lamp*.62,shaded*.55)*(k==5?.2:1.));
	float f=1.-abs(dot(n,eye));
	float e=smoothstep(.62,.66,f)*step(.05,dot(n,normalize(back_to)));
	if(k!=3) o+=back_c*e*.42*(1.-shaded)*c;
	if(rim.a>0.){ vec3 d=normalize(rim_at-wp); o+=rim.rgb*rim.a*step(.56,f)*step(.1,dot(n,d))*.8; }
	if(hue!=0.) o=mix(o,vec3(o.b,o.g*.60,o.r),smoothstep(.06,.20,o.b-o.r));
	o=mix(o,tint.rgb,tint.a)*(1.-dim)+vec3(flash);
	ALBEDO=mix(o,vec3(1.),blank);
}
