shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
varying vec3 d;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float puffs(vec2 p){ return noise(p)*0.6+noise(p*2.3+7.0)*0.28+noise(p*5.1)*0.12; }
void vertex(){ d = normalize(VERTEX); }
void fragment(){
	vec3 n = normalize(d); float h = n.y; float a = atan(n.x, -n.z);
	vec3 c = mix(vec3(1.0,0.48,0.66), vec3(0.62,0.36,0.86), smoothstep(-0.04,0.12,h)); c = mix(c, vec3(0.27,0.30,0.78), smoothstep(0.08,0.34,h)); c = mix(c, vec3(0.10,0.13,0.42), smoothstep(0.3,0.85,h));
	vec3 m = normalize(vec3(0.20,0.36,-0.90)); float q = acos(clamp(dot(n,m),-1.0,1.0)); vec3 mx = normalize(cross(vec3(0,1,0),m)); vec2 mu = vec2(dot(n,mx), dot(n,cross(m,mx)));
	c = mix(c, vec3(0.80,0.92,1.0), 0.42*smoothstep(0.34,0.12,q));
	vec3 moon = mix(vec3(1.0,0.99,0.88), vec3(0.90,0.90,0.86), step(0.56, noise(mu*15.0+4.0)));
	c = mix(c, vec3(0.13,0.12,0.34), smoothstep(0.1325,0.1305,q)); c = mix(c, moon, smoothstep(0.128,0.126,q));
	float sp = a+TIME*0.002; vec2 rd = vec2(cos(sp), sin(sp)); vec2 p = rd*(2.4+h*7.5)+11.0;
	float band = smoothstep(0.03,0.13,h)*(1.0-smoothstep(0.32,0.6,h)); float e = puffs(p)*band; float lo = puffs(p+rd*0.16)*band;
	vec3 cl = mix(vec3(0.45,0.40,0.86), vec3(0.98,0.68,0.88), step(lo, 0.50));
	c = mix(c, vec3(0.16,0.13,0.38), smoothstep(0.487,0.491,e)); c = mix(c, cl, smoothstep(0.497,0.501,e));
	vec2 g = vec2(a*22.0, h*26.0); float s = hash(floor(g)); vec2 f = abs(fract(g)-0.5); float tw = 0.6+0.4*sin(TIME*2.0+s*90.0);
	c += vec3(1.0,0.96,0.9)*step(0.955,s)*tw*smoothstep(0.10,0.0,f.x*f.y*14.0+max(f.x,f.y)*0.42)*smoothstep(0.24,0.5,h)*(1.0-smoothstep(0.49,0.5,e));
	ALBEDO = c;
}
