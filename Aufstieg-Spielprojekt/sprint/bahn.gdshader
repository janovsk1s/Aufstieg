shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

// UV = lateral offset and distance travelled along the viaduct, both in metres.
uniform sampler2D stone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuff : filter_linear_mipmap, repeat_enable;
uniform vec3 side_color : source_color;
uniform vec3 haze : source_color = vec3(.75,.85,1.);
uniform vec3 sky : source_color = vec3(.15,.43,.83);
uniform vec3 sun : source_color = vec3(1.,.73,.41);
uniform vec3 solar_axis = vec3(.26,.285,-1.);
uniform float wetness = .4;
uniform float night = .0;
uniform int region = 0;
uniform bool snow = false;
const vec3 LED = vec3(.808,1.,.044);

void fragment(){
	vec2 p=UV;
	float x=abs(p.x);
	float y=p.y;
	vec2 fw=max(fwidth(p)*.58,vec2(.0001));
	float a=min(fw.x,.24);
	float b=min(fw.y,.43);
	float fine=1.-smoothstep(.007,.065,fw.x+fw.y);
	float close_up=1.-smoothstep(.03,.46,fw.x+fw.y);
	float dash=repeat_dist(y,6.);
	float lane=abs(x-1.75);
	float track=repeat_dist(x,3.5);
	float panel=cell_hash(floor((p+vec2(1.75,0.))/vec2(3.5,6.)));

	// Four scales: aggregate, rolled-in wear, large drying patches, plates.
	vec2 grain_uv=p/2.65;
	float stone_value=texture(stone,grain_uv).g-.274;
	float rough=texture(stone_r,grain_uv).r-.661;
	vec2 slopes=(texture(stone_n,grain_uv).rg-.5)*2.;
	float rub=texture(scuff,p*vec2(.42,.112)).r-.284;
	float broad=field(p*vec2(.43,.23));
	float streak=field(p*vec2(5.3,.52));
	float wear=field(p*vec2(2.7,2.1));
	float tread=1.-smoothstep(.08,.38,abs(track-.92+streak*.046));
	float damp=smoothstep(.57,.84,broad*.65+wear*.28+streak*.07+stone_value*.6+rub*.37+wetness*.35);
	damp*=wetness*(1.-tread*.54);
	vec3 col=vec3(.236,.265,.304)+vec3(.035*panel+.043*(streak-.5)+.058*(broad-.5));
	col+=stone_value*1.48+rub*.39;
	col*=1.-.19*tread-.24*damp;
	// Two-piece flush expansion covers, shock gasket, counterbored fasteners.
	float cover=stripe_at(lane,.185,a);
	float seam=stripe_at(dash,.022,b)*close_up;
	float slot=stripe_at(lane-.208,.014,a)*close_up;
	float lip=stripe_at(lane-.23,.007,a)*fine;
	float pin=length(vec2(lane-.275,dash-.106));
	float bolt=stripe_at(pin,.036,a+b)*fine;
	float head=stripe_at(pin,.025,a+b)*fine;
	col=mix(col,vec3(.077,.092,.117)+rub*.29,cover);
	col=mix(col,vec3(.041,.051,.069),max(slot,max(seam,bolt)));
	col+=vec3(.21,.22,.255)*(lip+head+stripe_at(dash-.031,.009,b)*fine);
	col-=vec3(.19)*head*stripe_at(pin,.011,a+b);
	// A worn thermoplastic strip with reflective studs between the dashes.
	float chipped=clamp(.97+stone_value*2.7-max(rub,0.)*.83-.10*tread,.56,1.);
	vec3 chalk=vec3(.88,.897,.869)*chipped;
	float lane_paint=stripe_at(lane,.08,a)*smoothstep(.95-b,1.04+b,dash);
	float stud=stripe_at(lane,.086,a)*stripe_at(dash-.49,.076,b)*close_up;
	float arrow=abs(mod(y+.72*x+2.6,24.)-5.2);
	float chevron=stripe_at(arrow-.53,.177,max(a,b))*(1.-smoothstep(.79-a,.79+a,x));
	float white=max(max(lane_paint,chevron*.79),stripe_at(x-4.64,.045,a));
	col=mix(col,chalk,white);
	col=mix(col,vec3(.55,.65,.71),stud);

	// Drain slots and painted maintenance shoulders sit outside the lanes.
	float outside=smoothstep(4.79-a,4.79+a,x);
	float rim=smoothstep(5.14-a,5.14+a,x);
	float bands=smoothstep(.23-a-b,.32+a+b,repeat_dist(y+x*.71,1.2));
	float grooves=stripe_at(x-5.61,.17,a)*bands*close_up;
	col=mix(col,vec3(.074,.086,.099)+rub*.34,outside);
	col=mix(col,side_color*(.79+rub*.69+stone_value),rim);
	col=mix(col,vec3(.058,.071,.089),grooves);
	float drain=stripe_at(x-5.303,.082,a)*close_up;
	float ribs=stripe_at(repeat_dist(y,.132),.038,b)*fine;
	col=mix(col,vec3(.157,.17,.19)*(1.-ribs*.89),drain);
	float rail=stripe_at(x-4.962,.039,a)*smoothstep(.31-b,.36+b,dash);
	col=mix(col,LED,rail);
	col*=1.-.33*smoothstep(5.42,6.,x);
	float glow=exp(-abs(x-4.962)*7.4)*smoothstep(.0,.68,dash);

	// A shallow broken reflection. Trace a view ray to the flanking
	// architecture in track coordinates. No scene-copy or second camera.
	float metal=max(outside,max(cover,bolt));
	float varnish=max(white,metal);
	float slick=clamp(.12+.34*wetness+.54*damp+.39*varnish,0.,1.);
	vec2 bump=slopes*mix(1.46,.32,slick);
	bump.y+=(stripe_at(dash-.03,.014,b)*sign(mod(y+3.,6.)-3.))*.23*fine;
	bump.x+=sign(x-1.75)*sign(p.x)*lip*.16;
	vec3 normal=relief(NORMAL,VERTEX,p,bump);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normal);
	float side=sign(ray.x);
	float span=(17.-side*p.x)/max(.10,abs(ray.x));
	vec2 facade=vec2(y-span*ray.z,span*ray.y);
	float tower=cell_hash(vec2(floor(facade.x/23.),side));
	float mask=(1.-smoothstep(19.+tower*32.,28.+tower*32.,facade.y))*smoothstep(.04,.33,abs(ray.x));
	float floors=stripe_at(repeat_dist(facade.y,4.2),.53,.61);
	float room=cell_hash(floor(facade/vec2(3.3,4.2)));
	vec3 sky_tint=mix(haze,sky,smoothstep(.02,.85,ray.y));
	vec3 reflection=mix(sky_tint,vec3(.07,.105,.15)+haze*.18,mask);
	float lit=mix(.13,smoothstep(.49,.93,room)*floors,close_up);
	reflection+=mix(vec3(.24,.74,.98),vec3(1.,.51,.22),step(.74,room)*close_up)*lit*mask*(.31+night*.67);
	if(region>0){
		float ridge=field(vec2(facade.x*.053,side));
		float mountain=1.-smoothstep(.24*ridge,.27+.31*ridge,ray.y);
		vec3 cliff=region==1 ? vec3(.38,.156,.085) : vec3(.073,.157,.22);
		reflection=mix(sky_tint,cliff*(.59+.60*ridge),mountain*smoothstep(.03,.34,abs(ray.x)));
		col*=region==1 ? vec3(1.05,.96,.91) : vec3(.90,.99,1.08);
	}
	if(snow){
		float drift=field(p*vec2(2.4,.53))*.42+field(p*vec2(11.,2.8))*.105;
		float margin=smoothstep(5.58-a,5.83+a,x+drift);
		col=mix(col,vec3(.75,.855,.94)*(.93+drift*.14),margin);
		slick*=1.-margin*.84;
	}
	float glare=clamp(dot(normalize(solar_axis),ray),0.,1.);
	reflection+=sun*(.47*pow(glare,24.)+.41*pow(glare,145.));
	float fresnel=pow(1.-clamp(dot(normal,VIEW),0.,1.),3.);
	float film=(.024+.32*fresnel+.11*damp)*slick*(.57+.43*close_up);
	float light_pool=exp(-abs(x-4.99)*2.65)*night;
	vec3 light=LED*(rail*.65+glow*(.067+.13*night)+light_pool*.078);
	light+=side_color*light_pool*.12+vec3(.43,.74,1.)*stud*.43;
	light+=white*vec3(.08,.11,.14)*(.2+night*.8);
	ALBEDO=max(vec3(.008),col*(1.-film*.76));
	NORMAL=normal;
	ROUGHNESS=clamp(.77-.50*slick+rough*2.23+rub*.39-.12*bolt,.23,.91);
	METALLIC=.045+metal*.23;
	SPECULAR=.245;
	EMISSION=light+reflection*film;
}
