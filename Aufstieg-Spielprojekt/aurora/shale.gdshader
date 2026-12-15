shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool ice;
uniform vec3 mist : source_color;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 w=pow(abs(normalize(axis)),vec3(3.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 uv=p*vec3(.066,.089,.065);
	float grain=dot(w,vec3(texture(face,uv.zy).g,texture(face,uv.xz).g,texture(face,uv.xy).g));
	vec2 st=w.x>w.z?uv.zy:uv.xy;
	if(w.y>.65)st=uv.xz;
	vec2 slope=(texture(rock_n,st).rg-.5)*1.95;
	float accent=texture(face,st*.28+vec2(.21,.56)).r;
	float coarse=texture(face,st*.084+vec2(.21,.53)).g;
	float strata=p.y+sin(.12*p.x+.074*p.z)*.61+.022*p.z+grain*.51;
	float layers=.48*sin(strata*1.49)+.35*sin(.54*strata+.8)+.3*sin(6.7*strata);
	float rock=.25+grain*.87+(accent-.5)*.8+layers*.137;
	float rise=smoothstep(0.,6.,p.y);
	float slope_mask=axis.y*.89+grain*.57+(accent-.5)*.74+(coarse-.53)*.41+.22*slope.y;
	float snow=smoothstep(.88,1.21,slope_mask);
	vec3 cliff=mix(vec3(.116,.153,.211),vec3(.36,.425,.48),coarse)*rock;
	vec3 cap=mix(vec3(.35,.52,.684),vec3(.78,.795,.885),grain);
	if(!ice)cap=mix(vec3(.05,.155,.115),vec3(.28,.368,.22),grain);
	float rim=smoothstep(.12,1.6,p.y);
	vec3 base=mix(cliff,cap*(.74+.28*accent),snow*rim);
	ALBEDO=base*(.67+.29*rim+.035*rise);
	NORMAL=relief(NORMAL,VERTEX,st,slope*(1.-snow*.8));
	ROUGHNESS=.88;
	SPECULAR=.13;
	EMISSION=vec3(.031,.055,.084)*(.54+snow*.33);
}
