shader_type spatial;
render_mode unshaded;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	vec3 p=local;
	vec3 ink=COLOR.rgb;
	float r=max(abs(p.x),dot(abs(p.xy),vec2(.5,.8660254)));
	float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float metal=step(ink.g,.5);
	float shine=sin(p.x*7.7+p.y*8.6+.7);
	float highlight=smoothstep(.70,1.,shine);
	vec3 aluminium=ink*.79+vec3(.18,.22,.28)*(highlight+.4*grazing);
	float edge=smoothstep(.0,.018,min(abs(r-.282),abs(r-.376)));
	vec3 ceramic=ink*(.76+.31*edge);
	ceramic+=vec3(.16,.18,.07)*(grazing+highlight);
	if(r<.172){
		float pin=1.-smoothstep(.0,.141,length(p.xy));
		ceramic=mix(ink,vec3(.988,1.,.89),pin);
	}
	ALBEDO=mix(ceramic,aluminium,metal);
}
