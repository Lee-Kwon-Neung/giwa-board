shader_type canvas_item;
// 촬영 마무리: 밝은 곳이 은은하게 번지고, 가장자리가 살짝 가라앉고, 필름결이 아주 조금 얹힌다.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 mood = vec3(1.0);
uniform vec3 place = vec3(1.0);   // 장소마다 다른 색
uniform float mono = 0.0;         // 1 뒤집힌 흑백, 2 흑백
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
void fragment(){
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb; vec3 b = textureLod(screen, SCREEN_UV, 3.2).rgb*0.55+textureLod(screen, SCREEN_UV, 4.8).rgb*0.45;
	vec3 g = max(b-0.56, vec3(0.0)); c = 1.0-(1.0-c)*(1.0-g*0.62); c = mix(c, c*c*(3.0-2.0*c), 0.16); c *= mix(vec3(1.0), mood, 0.35); c *= mix(vec3(1.0), place, 0.62);
	vec2 q = SCREEN_UV-0.5; c *= 1.0-dot(q,q)*0.34; c += (hash(floor(FRAGCOORD.xy*0.5)+floor(TIME*12.0)*17.0)-0.5)*0.022; if(mono > 0.5){ float l = dot(textureLod(screen, SCREEN_UV, 0.0).rgb, vec3(0.30,0.55,0.15)); float s = smoothstep(0.50, 0.56, l); c = mono < 1.5 ? mix(vec3(1.0), vec3(0.04,0.02,0.09), s) : mix(vec3(0.06,0.03,0.11), vec3(1.0), s); }
	COLOR = vec4(c, 1.0);
}
