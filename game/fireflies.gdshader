shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,shadows_disabled,cull_disabled;
uniform float evening=0.;
varying float intensity;
void vertex(){
	vec3 q=MODEL_MATRIX[3].xyz;
	float t=TIME*.62+float(INSTANCE_ID)*3.12;
	q.xz=mod(q.xz-CAMERA_POSITION_WORLD.xz+vec2(11.)+vec2(sin(t*.65),cos(t)),vec2(22.))-11.+CAMERA_POSITION_WORLD.xz;
	q.y+=.32*sin(t*1.52);
	vec4 v=VIEW_MATRIX*vec4(q,1.);
	intensity=smoothstep(1.,2.6,-v.z)*(1.-smoothstep(7.,10.,-v.z))*(.58+.37*sin(t*2.3));
	v.xy+=VERTEX.xy*(1.+evening);
	POSITION=PROJECTION_MATRIX*v;
}
void fragment(){
	float r=length(UV-.5);
	ALBEDO=mix(vec3(1.,.85,.58),vec3(.99,.95,.38),evening);
	ALPHA=(1.-smoothstep(.05,.48,r))*intensity;
}