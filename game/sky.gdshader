shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
varying vec3 d;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7)))*43758.5453); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex(){ d = normalize(VERTEX); }
void fragment(){
	vec3 n = normalize(d); float h = n.y; float a = atan(n.x, -n.z);
	vec3 c = mix(vec3(1.0,0.70,0.44), vec3(0.93,0.50,0.47), smoothstep(-0.05,0.16,h)); c = mix(c, vec3(0.42,0.36,0.62), smoothstep(0.1,0.42,h)); c = mix(c, vec3(0.16,0.20,0.44), smoothstep(0.36,0.95,h));
	// 큰 보름달
	vec3 m = normalize(vec3(-0.28,0.40,-0.87)); float q = acos(clamp(dot(n,m),-1.0,1.0));
	vec3 mx = normalize(cross(vec3(0,1,0),m)); vec2 mu = vec2(dot(n,mx), dot(n,cross(m,mx)));
	c = mix(c, vec3(1.0,0.86,0.66), 0.55*smoothstep(0.36,0.13,q));
	float stain = step(0.56, noise(mu*15.0+4.0)); vec3 moon = mix(vec3(1.0,0.96,0.80), vec3(0.95,0.85,0.64), stain);
	c = mix(c, vec3(0.16,0.09,0.17), smoothstep(0.1525,0.1505,q)); c = mix(c, moon, smoothstep(0.148,0.146,q));
	// 붓으로 툭툭 찍은 구름
	float sp = a+TIME*0.0015; vec2 rd = vec2(cos(sp), sin(sp)); vec2 p = rd*(2.4+h*7.5)+11.0; float w = noise(p*vec2(1.0,1.0))*0.6+noise(p*2.3+7.0)*0.28+noise(p*5.1)*0.12;
	float band = smoothstep(0.02,0.12,h)*(1.0-smoothstep(0.35,0.62,h)); float e = w*band; float lo = noise(p+rd*0.16)*0.6+noise((p+rd*0.16)*2.3+7.0)*0.28+noise((p+rd*0.16)*5.1)*0.12;
	vec3 cl = mix(vec3(0.80,0.50,0.58), vec3(1.0,0.87,0.72), step(lo*band, 0.50));
	c = mix(c, vec3(0.36,0.20,0.34), smoothstep(0.482,0.488,e)); c = mix(c, cl, smoothstep(0.496,0.502,e));
	// 별
	vec2 g = vec2(a*22.0, h*26.0); float s = hash(floor(g)); vec2 f = fract(g)-0.5; c += vec3(1.0,0.94,0.8)*step(0.965,s)*smoothstep(0.12,0.05,length(f))*smoothstep(0.45,0.7,h);
	ALBEDO = c;
}
