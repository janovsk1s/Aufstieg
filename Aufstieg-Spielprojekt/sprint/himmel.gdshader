shader_type sky;


uniform vec3 zenith : source_color = vec3(0.10, 0.46, 0.82);
uniform vec3 horizon : source_color = vec3(1.0, 0.951, 0.82);
uniform vec3 cumulus : source_color = vec3(1.0, 0.994, 0.951);
uniform vec3 disc : source_color = vec3(1.0, 0.27, 0.052);
uniform vec3 solar_axis = vec3(0.26, 0.285, -1.0);
uniform float motion = 0.0;
uniform float eclipse = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 x = floor(p);
	vec2 f = fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(x),hash(x+vec2(1.0,0.0)),f.x),
	           mix(hash(x+vec2(0.0,1.0)),hash(x+1.0),f.x),f.y);
}
float clouds(vec2 p){
	mat2 warp = mat2(vec2(1.67,1.25),vec2(-1.25,1.67));
	float c=0.0, w=.52;
	for(int i=0;i<5;i++){
		c+=w*noise2(p);
		p=warp*p+vec2(38.1,14.2);
		w*=.5;
	}
	return c;
}
void sky(){
	vec3 ray=EYEDIR;
	float y=max(0.0,ray.y);
	vec3 base=mix(horizon,zenith,pow(smoothstep(-.075,.78,y),.47));
	vec3 sun=normalize(solar_axis);
	float r=length(sun-ray);
	if(AT_CUBEMAP_PASS){
		COLOR=base;
	}else{
		vec2 p=ray.xz/(y+.07)*vec2(.65,1.05)+vec2(motion,3.8);
		float broad=clouds(p);
		float thin=clouds(p*vec2(1.2,5.2)+41.7);
		float cover=smoothstep(.525,.685,broad*.86+thin*.14)*.76;
		cover+=smoothstep(.59,.82,thin)*.24;
		base=mix(base,cumulus,cover*smoothstep(-.01,.10,y));
		base=mix(base,cumulus,.14*exp(-r*3.1));
		float stripe=ray.y+.135*ray.x-.285;
		base=mix(base,cumulus,(1.0-smoothstep(.0007,.0024,abs(stripe)))*.74);
		base=mix(base,cumulus,(1.0-smoothstep(.0003,.0013,abs(stripe-.005)))*.44);
		// Red solar marker echoes the courier's visor on the start screen.
		vec3 ball=mix(disc,horizon,.13+.14*cover+.20*(1.0-smoothstep(0.0,0.05,y)));
		base=mix(base,ball,(1.0-smoothstep(.134,.136,r))*smoothstep(-.05,.08,y));
		if (eclipse > 0.0) {
			float glow=exp(-abs(r-.136)*42.0);
			float arc=1.0-smoothstep(.002,.005,abs(r-.139));
			base+=disc*(glow*.63+arc*.8)*eclipse;
			base=mix(base,zenith*.34,(1.0-smoothstep(.12,.122,r))*eclipse);
			vec2 uv=ray.xy/(.001+abs(ray.z))*128.0;
			float star=step(.994,hash(floor(uv)))*(1.0-smoothstep(.025,.16,length(fract(uv)-.5)));
			base+=vec3(.62,.85,1.)*star*smoothstep(.12,.42,ray.y)*smoothstep(.15,.16,r)*eclipse;
		}
		COLOR=base;
	}
}
