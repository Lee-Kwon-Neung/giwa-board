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
uniform vec4 rim=vec4(0.);
uniform vec3 rim_at=vec3(0.);
uniform vec3 back_to=vec3(0.,1.,0.);
uniform vec3 back_c=vec3(0.);
varying vec3 wp;
varying vec3 wn;
varying flat float kind;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wn=mat3(MODEL_MATRIX)*NORMAL; kind=floor(COLOR.r*32.+.5); }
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
