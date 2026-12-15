shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;

// A low, moving glacial surface. Reflect the frozen sky map and the visible
// shoreline, with stretched wavelets, lit glints and a falloff near the banks.
uniform sampler2D horizon : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float local_time;
uniform vec3 tint=vec3(1.);
uniform vec3 player;
uniform float current;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 ray=normalize(world-CAMERA_POSITION_WORLD);
	float range=distance(world,CAMERA_POSITION_WORLD);
	float t=local_time*.082;
	vec2 uv=world.xz*vec2(.064,.142);
	vec2 ripple=texture(waves,uv+vec2(t*.3,t*.7)).rg-.5;
	ripple+=.66*(texture(waves,uv.yx*1.61+vec2(-t*.8,t*.45)).gr-.5);
	vec2 swell=texture(waves,world.xz*vec2(.017,.062)+vec2(.29*t,.47*t)).rg-.5;
	ripple+=.57*swell;
	ripple+=vec2(.009*sin(world.x*.74+world.z*1.9+t*19.),.026*sin(world.z*2.7+t*23.));
	float fade=1.-smoothstep(68.,285.,range);
	vec3 dir=vec3(ray.x,-ray.y,ray.z);
	vec2 st=vec2(.5+.605*atan(dir.x,-dir.z+.001)/max(1.,1.+abs(dir.x)*.42),.63-.77*asin(dir.y));
	vec2 perturb=ripple*vec2(.18,.24);
	vec3 sky=textureLod(horizon,st+perturb,1.3).rgb*tint;
	float grazing=pow(clamp(1.+ray.y,0.,1.),2.55);
	vec3 water=mix(vec3(.015,.096,.165),vec3(.039,.34,.42),.48+dot(ripple,vec2(.45,.36)));
	vec3 col=mix(water,sky,.18+.57*grazing);
	vec4 projected=PROJECTION_MATRIX*VIEW_MATRIX*vec4(CAMERA_POSITION_WORLD+dir*68.,1.);
	vec2 coord=projected.xy/max(.01,projected.w)*.5+.5+perturb;
	float visible=smoothstep(.0,.08,min(min(coord.y,1.-coord.y),min(coord.x,1.-coord.x)));
	if(projected.w>0. && visible>.01){
		vec3 sample_col=textureLod(scene,coord,1.7+1.6*fade).rgb;
		float banks=smoothstep(.27,.93,abs(ray.x));
		col=mix(col,sample_col*tint,visible*(.19+.57*banks)*grazing);
	}
	float sun=1.-abs(dir.x-.345+perturb.x*.65);
	float spark=smoothstep(.12,.29,ripple.y+abs(ripple.x)*.5);
	col+=vec3(.9,.51,.24)*pow(max(0.,sun),28.)*(.13+.66*spark)*grazing;
	vec2 offset=world.xz-player.xz;
	float away=abs(offset.x);
	float behind=clamp(offset.y,0.,15.);
	float wake=abs(away-1.08-.3*behind+ripple.y*1.8);
	float strength=smoothstep(-1.,1.,offset.y)*(1.-smoothstep(1.,12.,behind));
	col+=vec3(.14,.41,.42)*exp(-wake*1.77)*strength*(.5+spark)*current;
	col*=1.-.52*exp(-.51*dot(offset*vec2(.72,.5),offset*vec2(.72,.5)));
	ALBEDO=mix(col,vec3(.44,.62,.71),.58*(1.-fade));
}
