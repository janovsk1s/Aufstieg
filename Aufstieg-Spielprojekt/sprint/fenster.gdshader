shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

// A sealed window unit with a recessed ceiling, desk-height partitions,
// roller shades and a cool outer coating. The rooms are ray/box intersections
// in the glass shader, so no extra geometry is needed behind each floor.
uniform vec3 sky : source_color=vec3(.11,.38,.72);
uniform vec3 haze : source_color=vec3(.84,.9,1.);
uniform vec3 sun : source_color=vec3(1.,.79,.52);
uniform vec3 solar_axis=vec3(.26,.285,-1.);
uniform float night=0.;
varying vec3 pos;
varying vec3 n;
varying vec3 right;

void vertex(){
	pos=VERTEX;
	n=MODEL_NORMAL_MATRIX*NORMAL;
	right=normalize(vec3(NORMAL.z,0.,-NORMAL.x)+vec3(.00001,0.,0.));
}
void fragment(){
	vec2 pane=vec2(dot(pos,right),pos.y)/vec2(2.42,3.55);
	vec2 aa=clamp(fwidth(pane)*.54,vec2(.0001),vec2(.34));
	vec2 cell=floor(pane);
	vec2 st=fract(pane);
	vec2 margin=min(st,vec2(1.)-st);
	float key=floor(dot(pos.xz,vec2(-right.z,right.x))*.67);
	float room=cell_hash(cell+vec2(key,0.));
	float group=cell_hash(vec2(floor(cell.x/3.)+key,cell.y));
	float wide=cell_hash(vec2(cell.x,key));
	float fine=1.-smoothstep(.043,.21,aa.x+aa.y);
	vec3 front=normalize(n);
	vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
	float cosine=max(.001,dot(front,eye));
	vec2 gaze=-vec2(dot(eye,vec3(front.z,0.,-front.x)),eye.y)/max(cosine,.08);
	vec2 direction=gaze*vec2(1.47,1.0);
	vec2 dist=mix(st,1.-st,step(vec2(0.),direction))/max(abs(direction),vec2(.0002));
	float depth=min(min(dist.x,dist.y),1.);
	vec2 hit=clamp(st+depth*direction,vec2(0.),vec2(1.));
	float back=step(1.,depth);
	float ceiling=step(dist.y,dist.x)*step(dist.y,1.)*step(.0,direction.y);
	float partition=smoothstep(.285,.33,hit.y);
	float lamp=stripe_at(depth-.56,.26,.055)*stripe_at(hit.x-.52,.075,.045);
	float overhead=ceiling*(.15+.84*lamp);
	float suspended=back*stripe_at(hit.y-.84,.038,aa.y)*stripe_at(hit.x-.5,.31,aa.x);
	float occupied=smoothstep(.37,.69,group*.69+room*.31);
	vec3 lamp_color=mix(vec3(.48,.82,1.),vec3(1.,.621,.285),smoothstep(.41,.69,room+.17*group));
	float blinds=step(.51,wide)*smoothstep(.72-.46*room-aa.y,.734-.46*room+aa.y,st.y);
	float rows=.15*fine*stripe_at(repeat_dist(st.y,.061),.017,aa.y);
	vec3 inside=vec3(.036,.054,.082)*(.64+.37*back+.24*partition);
	inside+=lamp_color*occupied*(.26+.74*night)*(.12+.26*partition+.43*suspended+.57*overhead);
	inside=mix(inside,mix(haze,vec3(.31,.38,.52),.47)*(.27-rows*.53)+lamp_color*occupied*.085,blinds*.87);
	float ledge=smoothstep(.0,.146,margin.y);
	float reveal=smoothstep(.0,.09,margin.x);
	inside*=.55+.45*ledge*reveal;

	// Angular sky tint, neighbouring silhouettes and slightly warped panes.
	vec3 ray=reflect(-eye,front);
	ray.xy+=(st-.5)*vec2(.014,.019)+(room-.5)*.012;
	float az=atan(ray.x,ray.z+.00001)*8.5;
	float roof=cell_hash(vec2(floor(az),key*.01))*.51-.13;
	float skyline=smoothstep(roof-.026,roof+.04,ray.y);
	vec3 reflection=mix(sky*.44+haze*.128,mix(haze,sky,smoothstep(-.05,.74,ray.y)),skyline*.88);
	float solar=clamp(dot(ray,normalize(solar_axis)),0.,1.);
	reflection+=sun*(.35*pow(solar,14.)+.66*pow(solar,137.));
	float grazing=pow(1.-min(cosine,1.),3.);
	float fresnel=clamp(.27+.5*grazing+.15*wide,.0,.84);
	vec3 glass=mix(inside,reflection,fresnel*(1.-.41*night));
	float panel=smoothstep(.11,.18,st.y)*(1.-smoothstep(.79,.94,st.y));
	float fluorescent=stripe_at(st.y-.755,.026,aa.y)*stripe_at(st.x-.48,.34,aa.x);
	float lamp_on=smoothstep(.60,.81,group*.56+room*.44);
	glass+=lamp_color*lamp_on*night*mix(.17,panel*.37+fluorescent*.88,fine)*(1.-blinds*.69);
	glass+=sky*.11*skyline*(.92-.57*night);
	glass+=COLOR.rgb*vec3(.042,.083,.15)*(.79+.33*wide);
	float frame=1.-smoothstep(.006-aa.x,.012+aa.x,margin.x)*smoothstep(.008-aa.y,.021+aa.y,margin.y);
	float bead=stripe_at(margin.x-.02,.004,aa.x)*fine;
	float trim=clamp(frame*(.38+.62*fine)+abs(front.y),0.,1.);
	glass+=bead*vec3(.086,.11,.13);
	ALBEDO=mix(COLOR.rgb*.16,vec3(.085,.116,.15),trim);
	EMISSION=glass*(1.-trim*.93);
	METALLIC=.26;
	SPECULAR=.21;
	ROUGHNESS=.212+.061*group+.23*trim;
}
