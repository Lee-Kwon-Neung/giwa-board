shader_type spatial;
// 인물은 셀화(납작한 색과 두 단계 빛), 배경은 붓으로 칠한 물감 그림. COLOR.a*32가 무늬 번호.
render_mode specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap;
uniform float dim = 0.0;
uniform float flash = 0.0;          // 맞았을 때 하얗게
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0); // a만큼 이 색으로
uniform float cell = 0.0;           // 표정 칸 더하기
uniform sampler2D faces : filter_linear_mipmap;
uniform float iris = 0.0;           // 1이면 작은 눈동자
uniform vec2 turn = vec2(0.0);      // 카메라가 보는 각도에 맞춰 얼굴을 당긴다
uniform vec2 gaze = vec2(0.0);      // 눈동자가 보는 쪽 -1~1
uniform vec4 rim = vec4(0.0);       // 둘레에 비치는 네온: 색과 세기
uniform vec3 rim_at = vec3(0.0);
uniform float stain = 0.0;          // 검은 신호에 물든 정도
uniform float lamp = 1.0;           // 동네 불빛: 낮 0, 밤 1
uniform vec3 sky_lo = vec3(0.95,0.48,0.72);
uniform vec3 sky_hi = vec3(0.20,0.24,0.60);
uniform float wet = 1.0;            // 느린 기기에서는 0
uniform float blank = 0.0;          // 마지막 한 방에 배경을 비운다
uniform float rain = 0.0;
uniform float snow = 0.0;
uniform vec4 zone[3];               // 물든 구역: 가운데 x, z, 반지름, 물든 정도
uniform float hue = 0.0;            // 진화 갈래에 따라 돌리는 색
uniform float clean = 0.0;          // 1이면 원래 물건만 남긴다
uniform vec4 spark[3];              // 번쩍이는 빛: 자리와 세기
uniform vec4 spark_c[3];
varying float kind;
varying vec3 wp;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex(){ kind = floor(COLOR.a*32.0+0.5); if(clean > 0.5 && kind < 23.5){ VERTEX = vec3(0.0); } wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float ink(float d, float px, float w){ return (1.0-smoothstep(px*w*0.5, px*w*0.5+px, d))*clamp(0.09/px, 0.0, 1.0); }
float rect(vec2 p, vec2 a, vec2 b, float px){ vec2 q = min(p-a, b-p); return smoothstep(-px*0.5, px*0.5, min(q.x, q.y)); }
void fragment(){
	vec3 c = COLOR.rgb; vec2 u = UV; vec2 fw = fwidth(UV)+1e-5; float px = max(fw.x, fw.y);
	float line = 0.0; vec3 glow = vec3(0.0); int k = int(kind+0.5); float near = clamp(0.035/px, 0.0, 1.0); bool crease = true;
	bool scene = k >= 1 && k <= 23 && k != 7 && k != 9 && k != 10 && k != 15 && k != 17 && k != 18 && k != 19; float paint = 0.0;
	if(scene){ // 물감 얼룩과 붓자국
		vec2 q = u*vec2(0.55, 0.38)+wp.y*0.11; float b1 = noise(q*0.7+3.0); float b2 = noise(vec2(q.x*3.1+q.y, q.y*7.0)); paint = (b1-0.5)*0.75+(b2-0.5)*0.45+(noise(q*19.0)-0.5)*0.22*near; c *= 1.0+paint*0.30; c = mix(c, c*vec3(1.10,1.0,0.86), clamp(paint*1.6,0.0,1.0)); c = mix(c, c*vec3(0.88,0.97,1.14), clamp(-paint*1.6,0.0,1.0));
	}
	if(k == 1){ // 골판 지붕
		float a = fract(u.x/0.3); c *= mix(0.72, 1.08, smoothstep(0.1, 0.3, a)*(1.0-smoothstep(0.7, 0.92, a))); line = ink(abs(a-0.04)*0.3, fw.x, 1.4); crease = false;
	} else if(k == 2 || k == 16 || k == 23){ // 벽돌, 창 달린 벽
		if(k != 16){ float r = floor(u.y/0.2); vec2 q = vec2(u.x/0.46+mod(r,2.0)*0.5, u.y/0.2); vec2 f = fract(q); float h = hash(floor(q)); c *= mix(1.0, 0.92+0.16*h, near); line = max(ink(min(f.x,1.0-f.x)*0.46, fw.x, 1.0), ink(min(f.y,1.0-f.y)*0.2, fw.y, 1.0))*step(0.45, h)*0.6; }
		if(k != 2){
			vec2 z = vec2(2.7, 2.9); vec2 i = floor(u/z), p = fract(u/z)*z; float h = hash(i+floor(COLOR.r*91.0)); float wide = step(0.45, hash(i.yx+7.0));
			vec2 a = vec2(mix(0.78, 0.45, wide), 0.95), b = vec2(mix(1.92, 2.25, wide), 2.3); float in_ = rect(p, a, b, px); float fr = rect(p, a-0.09, b+0.09, px); float sill = rect(p, vec2(a.x-0.16, a.y-0.2), vec2(b.x+0.16, a.y-0.05), px);
			vec3 w = h < 0.34 ? vec3(0.17,0.21,0.40) : (h < 0.62 ? vec3(1.0,0.86,0.52) : (h < 0.84 ? vec3(1.0,0.95,0.80) : vec3(0.55,0.86,1.0))); float lit = step(0.34, h);
			float cur = step(0.62, hash(i+3.3))*(step(p.x, mix(a.x,b.x,0.27))+step(mix(a.x,b.x,0.73), p.x)); w = mix(w, w*vec3(0.82,0.72,0.78), clamp(cur,0.0,1.0)*lit); w = mix(mix(vec3(0.36,0.52,0.64), vec3(0.72,0.86,0.92), step(abs(fract((p.x+p.y*1.3)*0.42+h)-0.5), 0.16)*0.7), w, lamp); w += (1.0-lit)*0.16*step(abs(fract((p.x+p.y)*0.55+h)-0.5), 0.09);
			c = mix(c, vec3(0.90,0.89,0.93), sill); c = mix(c, vec3(0.20,0.18,0.30), fr); c = mix(c, w, in_); glow = w*0.55*lit*in_*lamp;
			float mid = max(ink(abs(p.x-(a.x+b.x)*0.5), fw.x, 2.0), 0.0)*in_; line = max(line*(1.0-fr), mid);
			line = max(line, ink(abs(p.y-(a.y-0.2)), fw.y, 1.2)*step(a.x-0.16, p.x)*step(p.x, b.x+0.16));
			float ac = step(0.66, hash(i+9.1)); float box = rect(p, vec2(1.75, 0.14), vec2(2.42, 0.62), px)*ac; c = mix(c, vec3(0.86,0.88,0.90), box); float fan = length(p-vec2(1.98, 0.38)); line = max(line*(1.0-box), box*max(ink(abs(fan-0.16), px, 1.4), ink(min(min(p.x-1.75, 2.42-p.x), min(p.y-0.14, 0.62-p.y)), px, 2.0))); glow *= 1.0-box;
		}
	} else if(k == 3){ // 축대 돌
		vec2 q = u/vec2(0.95, 0.5); q.x += mod(floor(q.y), 2.0)*0.5; vec2 i = floor(q), f = abs(fract(q)-0.5)*2.0; float d = 1.0-pow(pow(f.x,6.0)+pow(f.y,6.0),0.1666); c *= 0.92+0.16*hash(i); c = mix(c*mix(1.0,0.62,near), c, smoothstep(0.02, 0.06, d)); line = ink(abs(d-0.04)*0.25, px, 1.2)*0.7;
	} else if(k == 5){ float r = floor(u.y/0.24); c *= 0.92+0.16*hash(vec2(r, 1.0)); line = ink(fract(u.y/0.24)*0.24, fw.y, 1.2);
	} else if(k == 7){ vec2 f = abs(UV2-0.5); glow = c*0.6*lamp; line = max(ink(f.x, fwidth(UV2.x), 3.0), ink(f.y, fwidth(UV2.y), 3.0));
	} else if(k == 8){ // 잎: 붓으로 톡톡 찍은 세 가지 초록
		float n = noise(u*2.6)*0.6+noise(u*6.5+4.0)*0.4; float q2 = clamp(0.14/px,0.0,1.0); c = mix(c, c*vec3(0.66,0.78,0.82), step(n,0.40)*q2); c = mix(c, min(c*vec3(1.30,1.22,0.98),vec3(1.0)), step(0.60,n)*q2); c = mix(c, min(c*vec3(1.25,1.2,1.0),vec3(1.0)), step(0.74,n)*q2); crease = false;
	} else if(k == 10){ // 머리카락: 윤기 띠와 결
		vec3 vn2 = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz); float zig = 0.05*sin(atan(vn2.x,vn2.z)*17.0)+0.03*sin(atan(vn2.x,vn2.z)*31.0); float band = step(abs(vn2.y-0.50+zig), 0.075); c = mix(c, min(c*1.12+vec3(0.20,0.17,0.15), vec3(1.0)), band); c = mix(c, c*vec3(0.80,0.72,0.86), step(vn2.y+zig, -0.35)); crease = false;
	} else if(k == 9){ glow = c; crease = false;
	} else if(k == 12){ vec2 q = u/vec2(3.0, 1.6); line = max(ink(min(fract(q.x),1.0-fract(q.x))*3.0, fw.x, 1.2), ink(min(fract(q.y),1.0-fract(q.y))*1.6, fw.y, 1.2))*0.6;
	} else if(k == 13){ // 보도블록
		vec2 q = u/vec2(0.6, 0.3); q.x += mod(floor(q.y), 2.0)*0.5; float h = hash(floor(q)); c *= mix(1.0, 0.94+0.12*h, near); vec2 f = fract(q); line = max(ink(min(f.x,1.0-f.x)*0.6, fw.x, 1.0), ink(min(f.y,1.0-f.y)*0.3, fw.y, 1.0))*0.5*near;
	} else if(k == 15){ vec4 t = texture(atlas, u); c = t.rgb; glow = t.rgb*0.82*lamp; px = 0.02;
	} else if(k == 17){ // 얼굴: 살색 위에 표정
		if(UV2.y > 0.12 && u.x > 0.02 && u.x < 0.98 && u.y > 0.02 && u.y < 0.98){ float i = UV2.x+cell; if(cell < 0.5 && UV2.x > 3.5){ i += step(0.965, fract(TIME*0.27+UV2.x*0.37)); } vec4 t = texture(atlas, (vec2(mod(i, 8.0), floor(i/8.0))+u)*256.0/vec2(2048.0,1536.0)); c = mix(c, t.rgb, t.a); glow = t.rgb*t.a*0.12; } crease = false;
	} else if(k == 18){ u = vec2(u.x-turn.x*0.060*(1.0-abs(u.x-0.5)), u.y-turn.y*0.030); // 살아 있는 얼굴: 표정 칸, 흰자 안의 눈동자
		if(UV2.y > 0.10 && u.x > 0.01 && u.x < 0.99 && u.y > 0.01 && u.y < 0.99){
			bool big = UV2.x < 99.0; float b = big ? 0.0 : floor(UV2.x-99.5); float i = b+cell; float ii = big ? 10.0+iris : 12.0+floor(b/4.0); float n = big ? 4.0 : 8.0; vec2 o = big ? vec2(0.0) : vec2(0.0, 0.75);
			vec4 t = texture(faces, o+(vec2(mod(i, n), floor(i/n))+u)/n); vec2 g = u-gaze*vec2(0.030, 0.026); vec4 e = texture(faces, o+(vec2(mod(ii, n), floor(ii/n))+clamp(g, 0.01, 0.99))/n);
			float white = smoothstep(0.70, 0.80, min(t.r, min(t.g, t.b)))*step(0.5, t.a)*step(u.y, 0.66); c = mix(c, t.rgb, t.a); c = mix(c, e.rgb, e.a*white); glow = c*t.a*0.10*white; } crease = false;
	} else if(k == 24 || k == 25){ // 물든 동네 물건
		float a = noise(u*5.0+3.0)*0.65+noise(u*13.0)*0.35; float m = step(a, stain*0.62); float e2 = step(a, stain*0.62+0.05)*step(0.01, stain); if(k == 25){ glow = c*0.75; } c = mix(c, vec3(1.0,0.30,0.66), e2); c = mix(c, vec3(0.27,0.16,0.52), m); glow = mix(glow, vec3(0.30,0.06,0.18), e2*(1.0-m)); glow *= 1.0-m; crease = false;
	} else if(k == 19){ // 환한 가게 안
		vec2 z = vec2(1.7, 2.6); float x = fract(u.x/z.x)*z.x; float s = floor(u.y/0.42); vec2 g = vec2(floor(u.x/0.17), s); float good = step(0.14, fract(u.y/0.42))*step(fract(u.y/0.42), 0.35+0.5*hash(g))*step(u.y, 1.75); vec3 gc = 0.55+0.45*cos(6.283*(hash(g+2.0)+vec3(0.0,0.33,0.67))); vec3 w = mix(c, gc, good*0.62*clamp(0.05/px,0.0,1.0)); w = mix(w, vec3(1.0,1.0,0.94), step(2.0, u.y)*0.6); c = mix(w*0.95, w, lamp); glow = w*0.62*lamp; line = ink(min(x, z.x-x), fw.x, 5.0);
	} else if(k == 21){ line = ink(min(fract(u.y/0.22),1.0-fract(u.y/0.22))*0.22, fw.y, 1.0)*0.6; c *= 0.94+0.1*step(0.5, fract(u.y/0.22));
	} else if(k == 22){ // 먼 건물 불빛
		vec2 z = vec2(1.5, 1.7); vec2 p = fract(u/z); float h = hash(floor(u/z)+floor(COLOR.g*77.0)); float on = step(0.52, h)*max(lamp,0.0)*rect(p, vec2(0.22,0.25), vec2(0.78,0.75), max(fw.x/z.x, fw.y/z.y)); vec3 w = h < 0.78 ? vec3(1.0,0.82,0.48) : (h < 0.92 ? vec3(0.72,0.92,1.0) : vec3(1.0,0.60,0.80)); c = mix(c, w, on); glow = w*on*0.8*lamp;
	}
	if(crease && k != 7){ vec2 e = min(UV2, 1.0-UV2); vec2 w2 = fwidth(UV2)+1e-6; line = max(line, max(1.0-smoothstep(0.7,1.5,e.x/w2.x), 1.0-smoothstep(0.7,1.5,e.y/w2.y))*0.8*step(0.0001, e.x+e.y)*clamp(0.12/px,0.0,1.0)); }
	vec3 wn = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz); line = clamp(line, 0.0, 1.0);
	if((k == 4 || k == 13) && wet > 0.5 && wn.y > 0.97){ // 비 온 뒤: 젖은 바닥과 하늘이 비친 물웅덩이
		float p = noise(wp.xz*0.16+3.0)*0.62+noise(wp.xz*0.47)*0.38; float m = step(0.54-0.05*rain, p); vec3 r = reflect(-normalize((INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz), vec3(0,1,0)); float rip = (0.02+0.07*rain)*sin(wp.x*7.0+TIME*1.3)*sin(wp.z*9.0-TIME);
		vec3 s = mix(sky_lo, sky_hi, smoothstep(0.02,0.62,r.y+rip)); s = mix(s, vec3(2.6,2.4,1.9), step(0.9950,dot(r, normalize(vec3(0.20,0.36+rip*2.0,-0.90))))*lamp*step(0.05, sin(wp.z*5.0+sin(wp.x*1.7)*1.2+TIME*0.8)));
		c *= 0.80; line *= 1.0-m*0.85; float f = 0.45+0.5*pow(1.0-max(0.0,r.y), 2.0); c = mix(c, c*0.35, m); glow += s*m*f*0.62; glow += vec3(0.75,0.85,1.0)*0.28*step(0.528-0.05*rain, p)*(1.0-m); if(rain > 0.02){ vec2 q = wp.xz*1.7; vec2 i = floor(q); float h = hash(i); float a = fract(TIME*1.6+h*7.0); float l = length(fract(q)-0.5-0.25*vec2(sin(h*40.0),cos(h*40.0))); glow += vec3(0.8,0.9,1.0)*0.26*step(abs(l-a*0.24), 0.018+fw.x*0.6)*(1.0-a)*rain*clamp(0.06/px,0.0,1.0); }
	}
	if(snow > 0.01 && (scene || k == 0) && k != 19 && wn.y > 0.45){ float q = noise(wp.xz*0.55+7.0)*0.6+noise(wp.xz*2.3)*0.4; float lim = k == 4 ? 0.62 : 1.05; float m = step(q, snow*lim); c = mix(c, mix(vec3(0.90,0.94,1.0), vec3(0.50,0.60,0.86), lamp)-vec3(0.10,0.07,0.0)*step(q, snow*lim-0.35)*0.4, m); line *= 1.0-m*0.8; glow *= 1.0-m*0.6; }
	c = mix(c, scene ? c*vec3(0.40,0.36,0.46) : vec3(0.13, 0.07, 0.10), line); vec3 burst = vec3(0.0);
	for(int i = 0; i < 3; i++){ if(spark[i].w > 0.01){ vec3 d = spark[i].xyz-wp; float l = length(d); burst += spark_c[i].rgb*smoothstep(0.42, 0.50, (1.0-l/spark[i].w)*(0.55+0.45*max(0.0, dot(wn, d/max(l,0.01)))))*0.55; } }
	if(rim.a > 0.0){ vec3 vn = normalize(NORMAL); float f = 1.0-max(0.0, dot(vn, VIEW)); vec3 d = normalize(rim_at-wp); burst += rim.rgb*rim.a*step(0.56, f)*step(0.10, dot(wn, d)); c = mix(c, c*(rim.rgb*0.6+0.7), 0.25*rim.a*step(0.25, dot(wn, d))); }
	float inky = 0.0; for(int i = 0; i < 3; i++){ if(zone[i].w > 0.01){ float d = length(wp.xz-zone[i].xy); if(d < zone[i].z+2.0){ d += (noise(wp.xz*0.55+wp.y*0.6)-0.5)*3.2; float a = step(d, zone[i].z)*step(zone[i].z*(1.0-zone[i].w)*1.25, d); inky = max(inky, a); burst += vec3(0.95,0.35,0.75)*a*step(zone[i].z-0.35, d)*0.8; burst += vec3(1.0,0.95,0.6)*a*step(d, zone[i].z*(1.0-zone[i].w)*1.25+0.7)*step(zone[i].w, 0.99); } } }
	if(inky > 0.5){ float g = dot(c, vec3(0.33)); float b = step(noise(wp.xz*0.9+vec2(wp.y*1.3, TIME*0.10)), 0.36); c = mix(mix(c, vec3(g), 0.82)*vec3(0.66,0.54,0.92), vec3(0.20,0.12,0.34), b*0.72); c = max(c, vec3(0.16,0.10,0.28)); glow *= 0.12; glow += vec3(0.45,0.10,0.35)*step(abs(noise(wp.xz*0.9+vec2(wp.y*1.3, TIME*0.10))-0.375), 0.012); }
	if(hue != 0.0 && kind < 16.5){ vec3 ax = vec3(0.57735); c = c*cos(hue)+cross(ax, c)*sin(hue)+ax*dot(ax, c)*(1.0-cos(hue)); c = max(c, vec3(0.02)); }
	c = mix(c, tint.rgb, tint.a);
	ALBEDO = k == 9 ? vec3(0.0) : c*(1.0-dim)*(1.0-tint.a); glow = mix(glow, tint.rgb, tint.a); EMISSION = glow*(1.0-line)*(1.0-dim)+(c*0.7+0.3)*burst+vec3(flash); ROUGHNESS = 1.0; if(blank > 0.5){ ALBEDO = vec3(0.0); EMISSION = vec3(1.0); }
}
void light(){ // 얼굴에는 머리카락 그림자가 얼룩지지 않게 한다
	float a = abs(kind-17.5) < 0.8 ? max(ATTENUATION, 0.75) : ATTENUATION; float d = dot(NORMAL, LIGHT)+(abs(kind-17.5) < 0.8 ? 0.45 : 0.0); float s = smoothstep(0.02, 0.06, d)*smoothstep(0.40, 0.52, a);
	float shade = lamp < 0.5 ? smoothstep(0.52, 0.58, noise(wp.xz*0.034+vec2(TIME*0.022, TIME*0.012))*0.7+noise(wp.xz*0.11+TIME*0.02)*0.3)*0.55*(1.0-lamp*2.0) : 0.0; // 흘러가는 구름 그림자
	vec3 l = LIGHT_COLOR*s*(1.0-shade); l += LIGHT_COLOR*0.20*step(0.86, d)*s*float(kind < 0.5 || abs(kind-10.0) < 0.5); // 가장 밝은 셋째 색
	l += LIGHT_COLOR*vec3(0.26,0.02,0.05)*s*(1.0-smoothstep(0.06, 0.15, d))*float(kind < 0.5 || abs(kind-10.0) < 0.5 || abs(kind-17.5) < 0.8); // 빛과 그늘 사이의 붉은 테
	DIFFUSE_LIGHT += l*0.318; }
