shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform vec3 side_color : source_color = vec3(.02,.29,1.0);
uniform vec3 paint : source_color = vec3(.78,1.,.04);
uniform float lights = 1.0;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.3);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float line(float d,float w,float aa) {return 1.-smoothstep(w-aa,w+aa,abs(d));}
float rep(float x,float span) {return abs(mod(x+span*.5,span)-span*.5);}
void fragment(){
	vec2 p=UV;
	float x=abs(p.x);
	float y=p.y;
	float u=abs(rep(p.x+1.75,3.5));
	vec2 deriv=clamp(fwidth(p)*.60,vec2(.0001),vec2(.6));
	float a=deriv.x;
	float b=deriv.y;
	float gr=hash(floor(p*163.));
	float mask=1.-smoothstep(.018,.19,a+b);
	float dirt=noise2(p*vec2(8.,.98))*.072+noise2(p*vec2(1.1,.38))*.04;
	float panel=hash(floor((p+vec2(1.75,0.0))/vec2(3.5,6.)));
	float joint=rep(y,6.);
	vec3 col=vec3(.45,.495,.538)+panel*.043-dirt+.034;
	// Pale terrazzo panels, recessed joints and paired grip strips.
	col-=.06*line(u,.22,a);
	col-=.175*line(u,.053,a);
	col-=.12*line(joint,.018,b)*mask;
	col+=.07*line(joint-.027,.011,b)*mask;
	col-=.21*line(abs(x-1.75)-.23,.011,a)*mask;
	col-=.035*line(u-1.15,.082,a);
	float pin=length(vec2(u-.325,joint-.145));
	col-=.39*line(pin,.026,a+b)*mask;
	float dash=smoothstep(1.-b,1.+b,rep(y,6.));
	vec3 chalk=vec3(.92,.948,.94);
	col=mix(col,chalk,line(x-1.75,.085,a)*dash);
	col=mix(col,vec3(.09,.124,.155),smoothstep(4.82-a,4.82+a,x));
	col=mix(col,side_color,smoothstep(5.15-a,5.15+a,x));
	col=mix(col,chalk,line(x-4.64,.044,a));
	col=mix(col,chalk,line(x-5.06,.035,a));
	float bands=smoothstep(.19-a,.19+a,rep(y+x*.71,.96));
	col=mix(col,vec3(.14,.16,.19),line(x-5.6,.19,a)*bands*mask);
	float lamp=line(x-4.945,.042,a)*smoothstep(.3-b,.32+b,rep(y,6.));
	col=mix(col,paint,lamp);
	float chevron=abs(mod(y+.72*x+2.6,24.)-5.2);
	float arrow=line(abs(chevron-.53),.185,max(a,b))*(1.-smoothstep(.79-a,.79+a,x));
	col=mix(col,chalk,arrow*.72);
	float contact=1.-.24*smoothstep(5.44,6.,x);
	ALBEDO=max(vec3(.001),(col+mask*(gr-.5)*.055)*contact);
	ROUGHNESS=.57+.18*dirt+mask*.085*gr;
	METALLIC=.075;
	EMISSION=paint*lamp*.38*lights;
}
