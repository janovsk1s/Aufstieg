shader_type sky;

uniform vec3 zenith : source_color = vec3(.1,.46,.82);
uniform vec3 horizon : source_color = vec3(1.,.951,.82);
uniform vec3 cumulus : source_color = vec3(1.,.994,.951);
uniform vec3 disc : source_color = vec3(1.,.27,.052);
uniform vec3 solar_axis = vec3(.26,.285,-1.);
uniform float eclipse=0.;
uniform float night=0.;
uniform int region=0;
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint=vec3(1.);

float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float clouds(vec2 p){
	mat2 warp=mat2(vec2(1.67,1.25),vec2(-1.25,1.67));
	float c=0.,w=.52;
	for(int i=0;i<5;i++){
		c+=w*noise2(p);
		p=warp*p+vec2(38.1,14.2);
		w*=.5;
	}
	return c;
}
void sky(){
	vec3 ray=EYEDIR;
	vec3 sun=normalize(solar_axis);
	float y=max(.0,ray.y);
	float r=length(sun-ray);
	float radius=.099+eclipse*.027;
	vec3 base=mix(horizon,zenith,pow(smoothstep(-.044,.8,y),.445));
	vec3 warm=mix(disc,horizon,.27);
	if(AT_CUBEMAP_PASS){
		// Lower hemisphere represents bounce from the city, not a second sun.
		COLOR=base*(.24+.76*smoothstep(-.18,.19,ray.y))+warm*(.22*exp(-r*5.));
	}else if(region>0){
		// Project the distant plate by viewing direction, so the horizon
		// stays in world space even on a bend. Foreground terrain is 3D.
		float angle=atan(ray.x,-ray.z+.00001);
		float u=.5+.618*angle/(1.+abs(angle)*.375);
		float v=.596-.782*asin(clamp(ray.y,-1.,1.));
		vec2 uv=1.-abs(mod(vec2(u,v),2.)-1.);
		vec3 view=textureLod(vista,uv,0.).rgb;
		float horizon_band=exp(-abs(ray.y)*5.);
		view=mix(view*tint,view*horizon,.12*horizon_band);
		COLOR=mix(view,zenith,.45*smoothstep(.5,.83,ray.y));
	}else{
		vec2 p=ray.xz/(y+.103)*vec2(.94,1.33)+vec2(2.6,6.83);
		float broad=clouds(p);
		float cirrus=clouds(p*vec2(1.73,3.83)+broad*.8);
		float mass=broad*.72+cirrus*.28;
		float cover=smoothstep(.486,.71,mass);
		float edge=1.-smoothstep(.493,.64,mass);
		float cloudiness=smoothstep(.008,.165,y);
		float scatter=exp(-r*3.67);
		float glow=exp(-abs(r-radius)*16.);
		// Wisps, late light on thin edges, then denser patches in front.
		vec3 vapour=mix(zenith,cumulus,.39+.54*edge);
		vapour=mix(vapour,horizon,.21+.16*scatter);
		vapour+=warm*(.67*edge+.086)*scatter;
		base=mix(base,cumulus,smoothstep(.47,.814,cirrus)*.38*cloudiness);
		base=mix(base,vapour,cover*.93*cloudiness);
		base+=warm*(.36*scatter+.31*glow)*(1.-.73*eclipse);
		float angle=atan(ray.y-sun.y,ray.x-sun.x+.00001);
		float corona=.75+.21*sin(11.*angle+.52)+.096*sin(29.*angle+.28);
		base+=warm*corona*(.85*glow+.23*scatter)*eclipse;
		vec3 body=mix(disc,vec3(1.,.996,.83),(.78-.28*night)*(1.-smoothstep(.0,radius*1.41,r)));
		body+=vec3(.13,.095,.07)*glow;
		body=mix(body,mix(cumulus,disc,.48),smoothstep(.43,.738,mass)*.38);
		float shade=smoothstep(-.1,.1,y);
		base=mix(base,body,(1.-smoothstep(radius-.00095,radius+.00095,r))*shade);
		if(eclipse>.0){
			float limb=1.-smoothstep(.0,.004,abs(r-radius));
			base+=mix(disc,vec3(1.,.87,.55),.45)*limb*eclipse;
			base=mix(base,zenith*.34+disc*.077*glow,(1.-smoothstep(radius-.015,radius-.013,r))*eclipse);
			vec2 uv=ray.xy/(.001+abs(ray.z))*128.;
			float star=step(.994,hash(floor(uv)))*(1.-smoothstep(.025,.16,length(fract(uv)-.5)));
			base+=vec3(.62,.85,1.)*star*smoothstep(.12,.42,ray.y)*smoothstep(.15,.16,r)*eclipse;
		}
		COLOR=base;
	}
}
