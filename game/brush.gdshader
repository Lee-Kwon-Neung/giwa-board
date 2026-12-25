shader_type spatial;
// 붓으로 휙 그은 잔상: 끝으로 갈수록 갈라진다. UV.x는 0 새것 1 끝, UV.y는 폭, UV2.x는 씨앗
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
float hash(vec2 p){ p = fract(p*vec2(0.1031, 0.1030)); p += dot(p, p.yx+33.33); return fract((p.x+p.y)*p.x*7.13+p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void fragment(){ float hair = noise(vec2(UV.y*11.0+UV2.x*17.0, UV.x*1.6+UV2.x)); if(hair < UV.x*1.05-0.12 || abs(UV.y-0.5) > 0.5-0.10*noise(vec2(UV.x*9.0, UV2.x))){ discard; } ALBEDO = mix(COLOR.rgb, vec3(1.0), step(0.80, hair)*0.6); }
