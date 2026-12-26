// Material passes share one draw surface and the same lighting in WebGL.
uniform vec4 director = vec4(0.);
vec3 hair_pass(vec3 base,vec3 n,float light,float grazing){
	float h=n.y+.095*director.w+.03*sin(21.*n.z+7.*director.y);
	float streak=smoothstep(.25,.295,h)*(1.-smoothstep(.39,.44,h));
	return mix(base*vec3(.57,.53,.78),base,light)+vec3(.12,.16,.25)*streak+grazing*vec3(.08,.15,.25);
}
vec3 skin_pass(vec3 base,float key,float dot_eye,float shadow){
	float fade=smoothstep(-.66,-.54,key+.18*dot_eye);
	vec3 half_tone=mix(vec3(.80,.65,.71),vec3(1.,.996,.989),fade);
	return base*mix(half_tone,vec3(.82,.65,.79),shadow*.21);
}
vec3 iris_pass(vec3 base,vec3 n,vec3 eye){
	float glint=smoothstep(.978,.995,dot(n,normalize(eye+vec3(-.45,.49,0))));
	return mix(base*vec3(1.,.99,.95),vec3(1.,.998,.895),glint*.58);
}
vec3 fabric_pass(vec3 base,float light,float key,float edge){
	vec3 dark=base*vec3(.67,.52,.73)+vec3(.035,.014,.061);
	vec3 paint=mix(dark,base,light);
	paint=mix(paint,base*vec3(1.06,1.04,1.)+.034,smoothstep(.83,.87,key)*.8);
	return mix(paint,vec3(1.,.84,.58),edge*.49);
}
vec3 lens_pass(vec3 base,vec3 n,float eye){
	float band=step(.56,n.y+.28*n.x)*step(n.y+.28*n.x,.73);
	return mix(base*mix(vec3(.7,.54,.69),vec3(1.),step(-.35,n.y)),vec3(1.,.98,.73),max(band*.74,.47*pow(1.-eye,3.)));
}