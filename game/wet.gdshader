shader_type spatial;
// 젖은 바닥에 비친 간판과 불빛. 바닥 아래로 뒤집어 놓은 면을, 바닥의 물웅덩이 자리에서만 보이게 한다.
// UV2.x는 비치는 바닥의 높이. 깊이를 바닥에 맞춰 적으므로 앞에 선 물건에 올바로 가려진다.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float lamp = 1.0;
uniform sampler2D atlas : filter_linear_mipmap;
varying vec3 wp;
varying float base;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex(){ wp = VERTEX; base = UV2.x; }
void fragment(){
	vec3 cam = (INV_VIEW_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz; vec3 d = wp-cam; float t = (base+0.05-cam.y)/d.y; if(d.y > -0.001 || t < 0.0 || t > 1.0){ discard; }
	vec3 g = cam+d*t; if(g.z > 44.2 && g.z < 53.8 || g.z < -40.0 != base > 1.0 || g.z > -40.0 && g.z < 10.0){ discard; }
	float p = noise(g.xz*0.16+3.0)*0.62+noise(g.xz*0.47)*0.38; float m = smoothstep(0.535, 0.545, p); float damp = 0.05+0.95*m;
	int k = int(COLOR.a*32.0+0.5); vec3 c = COLOR.rgb; if(k == 15){ c = texture(atlas, UV).rgb; c = mix(vec3(dot(c, vec3(0.33))), c, 1.6)*0.42; c = max(c, vec3(0.0)); } if(k == 19){ c *= 0.6; } if(k == 0){ c *= UV.y; }
	float w = 0.35+0.65*step(0.42, noise(vec2(g.x*2.0, g.z*9.0)+TIME*0.35)); float dist = t*length(d);
	ALBEDO = c*damp*w*(0.18+0.44*lamp)*smoothstep(75.0, 30.0, dist);
	vec4 q = PROJECTION_MATRIX*(VIEW_MATRIX*vec4(cam+(g-cam)*0.997, 1.0)); DEPTH = q.z/q.w*0.5+0.5;
}
