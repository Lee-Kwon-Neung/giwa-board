shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform vec4 tile;
uniform vec3 light_tint=vec3(1.);
uniform float lean=0.;
uniform vec2 glance;
uniform bool kitty;
uniform float flick=0.;
uniform float dim=0.;
uniform float flash=0.;
uniform vec4 tint=vec4(0.);
uniform float blank=0.;
uniform float shaded=0.;
void vertex(){
 vec4 center=MODELVIEW_MATRIX[3];
 vec2 p=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
 float a=lean;
 center.xy+=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
 POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
 vec2 st=UV;
 st.x+=flick*(1.-smoothstep(.05,.44,st.y));
 // Move only the eye region, leaving the outer head drawing intact.
 float mask=1.-smoothstep(.033,.095,abs(st.y-(kitty?.54:.595)));
 st-=glance*vec2(.011,.006)*mask;
 st.x=mix(st.x,1.-st.x,tile.z);
 st.y+=(tile.w-.5)*.09*sin(3.14159*st.y);
 vec4 c=texture(sheet,(tile.xy+clamp(st,.009,.991))/vec2(9.,6.));
 if(c.a<.46) discard;
 vec3 color=c.rgb*light_tint*mix(vec3(1.),vec3(.88,.84,.95),shaded);
 ALBEDO=mix(mix(color,tint.rgb,tint.a)*(1.-dim)+vec3(flash),vec3(1.),blank);
}
