shader_type spatial;
// 진화와 소개 장면의 배경. mode 1 전기 그물 2 폭풍 고리 3 동네 불빛 4 붉은 그림자 5 흰 바탕과 햇살
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
uniform int mode = 1;
uniform float k = 0.0;
uniform vec3 a = vec3(0.1,0.3,0.6);
uniform vec3 b = vec3(0.4,0.9,1.0);
uniform vec3 c = vec3(1.0,0.9,0.4);
uniform float asp = 1.6;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void fragment(){
	vec2 p = (SCREEN_UV-0.5)*vec2(asp,-1.0); float t = floor(TIME*24.0)/24.0; float r = length(p); float an = atan(p.y, p.x); vec3 o = a;
	if(mode == 1){ // 사선으로 흐르는 전기 올
		vec2 q = vec2(p.x*0.86+p.y*0.5, -p.x*0.5+p.y*0.86); float w = q.y*9.0+0.6*sin(q.x*6.0+floor(q.y*9.0)*2.0-t*9.0); float l = abs(fract(w)-0.5); float rnd = hash(vec2(floor(w), floor(t*6.0))); o = mix(a, b, step(l, 0.10+0.20*rnd)); o = mix(o, c, step(l, 0.05*rnd+0.02)); o = mix(o, vec3(1.0), smoothstep(0.42, 0.0, r)*0.35);
	} else if(mode == 2){ // 솟구치는 구름 고리
		float z = 0.5/(r+0.08)+t*1.6; vec2 ring = vec2(cos(an), sin(an)); float n = noise(ring*1.7+vec2(z*0.5, z*1.6))*0.6+noise(ring*3.6+vec2(z*2.6, -z*1.4)+40.0)*0.4; o = mix(a, b, step(0.46, n)); o = mix(o, c, step(0.70, n)); float ry = fract(an*1.909859+floor(t*8.0)*0.37); o = mix(o, vec3(1.0), step(ry, 0.05)*step(0.22, r)*step(0.5, hash(vec2(floor(an*1.909859), floor(t*8.0))))); o = mix(o, vec3(1.0), smoothstep(0.38, 0.0, r)*0.5);
	} else if(mode == 3){ // 창문이 하나씩 켜지는 온 동네
		float z = 0.42/(r+0.05)+t*0.55; vec2 g = vec2(an*6.3662, z*5.0); vec2 i = floor(g), f = fract(g); float h = hash(i+mod(i.x+40.0,40.0)*0.0); float on = step(h, k*1.25); float win = step(0.18,f.x)*step(f.x,0.82)*step(0.2,f.y)*step(f.y,0.78); o = mix(a, a*1.35, win); o = mix(o, h < 0.6 ? c : b, win*on); o = mix(o, vec3(1.0,0.97,0.85), smoothstep(0.55, 0.0, r)*(0.35+0.5*k));
	} else if(mode == 4){ float s = step(0.5, fract(an*2.8647+t*0.25)); o = mix(a, b, s*0.6); o = mix(o, c, smoothstep(0.7, 0.0, r)*0.5); o *= 0.85+0.15*step(0.5, noise(p*7.0+t));
	} else { float s = step(0.5, fract(an*2.8647+t*0.12)); o = mix(a, b, s); o = mix(o, vec3(1.0), smoothstep(0.55, 0.05, r)); }
	ALBEDO = o;
}
