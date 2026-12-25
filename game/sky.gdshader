shader_type spatial;
// 붓으로 칠한 하늘. w는 낮, 노을, 밤의 섞임.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec3 w = vec3(1.0, 0.0, 0.0);
varying vec3 d;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float puffs(vec2 p){ return noise(p)*0.5+noise(p*2.1+7.0)*0.27+noise(p*4.3+3.0)*0.15+noise(p*9.0)*0.08; }
vec3 pick(vec3 a, vec3 b, vec3 c){ return a*w.x+b*w.y+c*w.z; }
void vertex(){ d = normalize(VERTEX); }
void fragment(){
	vec3 n = normalize(d); float h = n.y; float a = atan(n.x, -n.z);
	float br = (noise(vec2(a*9.0, h*46.0))-0.5)*0.05+(noise(vec2(a*30.0+h*9.0, h*150.0))-0.5)*0.022; float hh = h+br; // 가로 붓자국
	vec3 lo = pick(vec3(0.90,0.96,0.93), vec3(1.00,0.78,0.52), vec3(0.62,0.44,0.70)); vec3 mi = pick(vec3(0.60,0.85,0.96), vec3(0.96,0.56,0.52), vec3(0.27,0.31,0.66)); vec3 hi = pick(vec3(0.27,0.60,0.90), vec3(0.42,0.38,0.68), vec3(0.09,0.13,0.36));
	vec3 c = mix(lo, mi, smoothstep(-0.04, 0.24, hh)); c = mix(c, hi, smoothstep(0.18, 0.78, hh));
	vec3 m = normalize(vec3(0.20,0.36,-0.90)); float q = acos(clamp(dot(n,m),-1.0,1.0)); vec3 mx = normalize(cross(vec3(0,1,0),m)); vec2 mu = vec2(dot(n,mx), dot(n,cross(m,mx)));
	// 밤에는 달, 노을에는 낮게 걸린 해
	c = mix(c, vec3(0.76,0.86,1.0), w.z*0.40*smoothstep(0.42, 0.10, q)); vec3 moon = mix(vec3(1.0,0.98,0.88), vec3(0.88,0.88,0.82), smoothstep(0.5,0.62, noise(mu*15.0+4.0))); c = mix(c, moon, w.z*smoothstep(0.114, 0.110, q));
	vec3 s = normalize(vec3(0.34,0.13,-0.93)); float r = acos(clamp(dot(n,s),-1.0,1.0)); c = mix(c, vec3(1.0,0.90,0.62), w.y*0.75*smoothstep(0.55, 0.05, r)); c = mix(c, vec3(1.0,0.97,0.84), w.y*smoothstep(0.090, 0.086, r));
	// 뭉게구름: 위는 밝고 배는 그늘진 물감 덩어리
	float sp = a+TIME*0.0016; vec2 rd = vec2(cos(sp), sin(sp)); vec2 p = rd*(2.3+h*5.5)+vec2(11.0, 11.0-h*3.0); float band = smoothstep(0.02,0.12,h)*(1.0-smoothstep(0.34,0.66,h));
	float e = puffs(p)*band; float up = puffs(p-rd*0.20)*band; float k = smoothstep(0.445, 0.485, e); float lit = smoothstep(-0.05, 0.09, e-up+0.02); float core = smoothstep(0.46, 0.66, e);
	vec3 top = pick(vec3(1.0,1.0,0.98), vec3(1.0,0.86,0.68), vec3(0.62,0.64,0.88)); vec3 bot = pick(vec3(0.72,0.82,0.92), vec3(0.76,0.50,0.60), vec3(0.28,0.28,0.56)); vec3 cl = mix(bot, top, clamp(lit*0.75+0.35-core*0.35+br*3.0, 0.0, 1.0)); c = mix(c, cl, k*0.94);
	float wisp = smoothstep(0.62, 0.78, noise(vec2(a*5.0+TIME*0.002, h*34.0)))*smoothstep(0.30,0.44,h)*(1.0-smoothstep(0.55,0.8,h)); c = mix(c, top, wisp*0.42);
	vec2 g = vec2(a*22.0, h*26.0); float z = hash(floor(g)); vec2 f = fract(g)-0.5; float tw = 0.6+0.4*sin(TIME*1.6+z*90.0); c += vec3(1.0,0.96,0.88)*step(0.94,z)*tw*smoothstep(0.10,0.03,length(f))*smoothstep(0.2,0.45,h)*(1.0-k)*w.z;
	ALBEDO = c;
}
