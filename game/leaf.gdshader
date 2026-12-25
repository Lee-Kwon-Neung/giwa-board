shader_type spatial;
// 나무 밑에 어른거리는 잎 그림자
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float day = 1.0;
varying vec2 w;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 q = w+vec2(sin(TIME*0.9+w.y)*0.10, cos(TIME*0.7+w.x)*0.08); float r = length(UV-0.5)*2.0;
	float n = noise(q*2.3)*0.6+noise(q*5.1+3.0)*0.4; float m = step(0.44+0.42*r*r, n);
	ALBEDO = vec3(0.16,0.13,0.34); ALPHA = m*0.30*day*(1.0-step(1.0, r));
}
