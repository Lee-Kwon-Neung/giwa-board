shader_type spatial;
// 비, 벚꽃, 눈: 카메라 둘레 상자 안을 끝없이 도는 작은 조각들. 움직임은 모두 여기서 계산한다.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec3 now = vec3(0.0);   // 비, 벚꽃, 눈의 세기
uniform vec3 eye = vec3(0.0);
uniform vec3 wind = vec3(0.0);
varying float cut;
void vertex(){
	vec4 s = INSTANCE_CUSTOM; float k = now.x > 0.0 ? 0.0 : (now.y > 0.0 ? 1.0 : 2.0); float power = max(now.x, max(now.y, now.z)); cut = k;
	vec3 size = vec3(26.0, 16.0, 26.0); float fall = k == 0.0 ? 24.0 : (k == 1.0 ? 1.5 : 2.1); vec3 p = s.xyz*size; float t = TIME;
	p.y -= t*fall*(0.8+0.4*s.w); if(k > 0.5){ p.x += sin(t*0.9+s.w*40.0)*0.9+t*0.7; p.z += cos(t*0.7+s.x*30.0)*0.8; } else { p.x += t*2.0; }
	p -= eye; p = mod(p+size*0.5, size)-size*0.5; vec3 c = p+eye+vec3(0.0,2.0,0.0);
	vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 u = INV_VIEW_MATRIX[1].xyz; vec2 q = VERTEX.xy; vec3 o;
	if(k < 0.5){ o = r*q.x*0.012+normalize(vec3(0.085,-1.0,0.0)+wind*-0.02)*q.y*0.42; }
	else if(k < 1.5){ float a = t*(1.5+s.w*2.0)+s.x*20.0; q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q; o = (r*q.x*(0.35+0.65*abs(cos(a*1.3)))+u*q.y*0.62)*0.095; }
	else { o = (r*q.x+u*q.y)*(0.03+0.04*s.w); }
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(s.w < power ? c+o : vec3(0.0,-999.0,0.0), 1.0);
	UV = VERTEX.xy; COLOR = k < 0.5 ? vec4(0.86,0.94,1.0,1.0) : (k < 1.5 ? mix(vec4(1.0,0.72,0.80,1.0), vec4(1.0,0.88,0.90,1.0), s.x) : vec4(1.0));
}
void fragment(){ if(cut > 0.5 && length(UV) > 1.0){ discard; } if(cut > 0.5 && cut < 1.5 && UV.y > 0.45 && abs(UV.x) < 0.22){ discard; } ALBEDO = COLOR.rgb; }
