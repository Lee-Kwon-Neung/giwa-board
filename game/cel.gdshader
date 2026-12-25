shader_type spatial;
// 닌자 만화풍: 빛은 두 단계, 그늘은 푸른 보라, 무늬와 안쪽 선은 먹선. COLOR.a*32가 무늬 번호.
render_mode specular_disabled;
uniform float dim = 0.0;
varying float kind;
varying vec3 wp;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7)))*43758.5453); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex(){ kind = floor(COLOR.a*32.0+0.5); wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
// 화면에서 w픽셀 두께의 선. 멀어지면 사라진다.
float ink(float d, float px, float w){ return (1.0-smoothstep(px*w*0.5, px*w*0.5+px, d))*clamp(0.09/px, 0.0, 1.0); }
void fragment(){
	vec3 c = COLOR.rgb;
	vec2 u = UV; vec2 fw = fwidth(UV)+1e-5; float px = max(fw.x, fw.y);
	float line = 0.0; vec3 glow = vec3(0.0);
	float near = clamp(0.035/px, 0.0, 1.0);
	float wash = noise(u*0.45+wp.y*0.2)*0.6+noise(u*1.7)*0.4;
	int k = int(kind+0.5);
	if(k != 7 && k != 9) c *= 0.95+0.08*step(0.56, wash)-0.06*step(wash, 0.33);
	if(k == 1){ // 기와
		float a = fract(u.x/0.34); float row = u.y/0.42; float b = fract(row);
		c *= mix(0.62, 1.12, smoothstep(0.12, 0.3, a)*(1.0-smoothstep(0.72, 0.92, a)));
		c *= 0.94+0.12*hash(vec2(floor(u.x/0.34), floor(row)));
		line = max(ink(abs(a-0.04)*0.34, fw.x, 1.6), ink(b*0.42, fw.y, 1.2)*step(0.12, a));
	} else if(k == 2){ // 벽돌
		float r = floor(u.y/0.22); vec2 q = vec2(u.x/0.5+mod(r,2.0)*0.5, u.y/0.22); vec2 f = fract(q); float h = hash(floor(q));
		c *= 0.92+0.16*h; line = max(ink(min(f.x,1.0-f.x)*0.5, fw.x, 1.0), ink(min(f.y,1.0-f.y)*0.22, fw.y, 1.0))*step(0.42, h)*0.75;
	} else if(k == 3){ // 돌담
		vec2 q = u/vec2(0.72, 0.46); q.x += hash(vec2(floor(q.y), 3.0)); vec2 i = floor(q), f = fract(q); float j = hash(i);
		f = abs(f-0.5)*2.0; float d = 1.0-pow(pow(f.x,4.0)+pow(f.y,4.0),0.25);
		c = mix(c*0.55, c*(0.84+0.32*j), mix(1.0, smoothstep(0.03, 0.09, d), clamp(0.09/px,0.0,1.0))); line = ink(abs(d-0.06)*0.25, px, 1.3);
	} else if(k == 4){ // 아스팔트
		c *= 1.0+0.05*(step(0.7, noise(u*5.0))-0.3)*near; 
	} else if(k == 5){ // 나무
		float r = floor(u.y/0.24); c *= 0.9+0.2*hash(vec2(r, 1.0)); line = max(ink(fract(u.y/0.24)*0.24, fw.y, 1.2), 0.3*step(0.82, noise(vec2(u.x*1.2, u.y*26.0)))*clamp(0.012/px,0.0,1.0));
	} else if(k == 7){ // 불 켜진 창
		vec2 f = abs(fract(UV2*vec2(1.0))-0.5); glow = c*0.55; line = max(ink(abs(f.x), fwidth(UV2.x), 3.0), ink(abs(f.y), fwidth(UV2.y), 3.0));
	} else if(k == 8){ // 풀과 잎
		float n = noise(u*2.4); c *= 1.0+(0.3*step(0.5, n)-0.15)*clamp(0.12/px,0.0,1.0); line = 0.35*step(0.86, noise(u*vec2(9.0, 3.0)))*near;
	} else if(k == 9){ glow = c*(0.86+0.14*step(0.0, NORMAL.y)); }
	else if(k == 11){ // 창호지 살문
		vec2 f = fract(u/vec2(0.2, 0.2)); glow = c*0.35; float g = max(step(f.x, 0.16), step(f.y, 0.16)); c = mix(c, vec3(0.42,0.27,0.2), g*clamp(0.06/px,0.0,1.0)); glow *= 1.0-g;
	} else if(k == 12){ // 시멘트
		vec2 q = u/vec2(3.0, 1.6); line = max(ink(min(fract(q.x),1.0-fract(q.x))*3.0, fw.x, 1.2), ink(min(fract(q.y),1.0-fract(q.y))*1.6, fw.y, 1.2))*0.7; c *= 0.95+0.1*step(0.6, noise(u*vec2(0.6,2.4)));
	} else if(k == 13){ // 막새: 처마 끝 동그란 기와
		float a = (fract(u.x/0.34)-0.54)*0.34; float r = length(vec2(a, u.y-0.13)); line = ink(abs(r-0.11), px, 1.6); c = r < 0.11 ? c*1.25 : c*0.7;
	}
	if(k != 1 && k != 13 && k != 8){ vec2 e = min(UV2, 1.0-UV2); vec2 w2 = fwidth(UV2)+1e-6; line = max(line, max(1.0-smoothstep(0.7,1.5,e.x/w2.x), 1.0-smoothstep(0.7,1.5,e.y/w2.y))*0.8*step(0.0001, e.x+e.y)*clamp(0.12/px,0.0,1.0)); }
	c = mix(c, vec3(0.13, 0.09, 0.15), clamp(line, 0.0, 1.0));
	// 이 렌더러는 색을 그대로 내보내므로 감마 변환을 하지 않는다.
	ALBEDO = k == 9 ? vec3(0.0) : c*(1.0-dim); EMISSION = glow*(1.0-line); ROUGHNESS = 1.0;
}
void light(){ DIFFUSE_LIGHT += LIGHT_COLOR*smoothstep(0.02, 0.07, dot(NORMAL, LIGHT))*smoothstep(0.35, 0.55, ATTENUATION)/PI*3.1416*0.318; }
