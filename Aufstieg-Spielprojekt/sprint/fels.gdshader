shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

// Local metres keep the grain fixed on every outcrop when Endless rebases.
uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool ice=false;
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
	vec3 uv=p*vec3(.062,.089,.062);
	float grain=dot(w,vec3(texture(face,uv.zy).g,texture(face,uv.xz).g,texture(face,uv.xy).g));
	vec2 st=w.x>w.z ? uv.zy : uv.xy;
	if(w.y>.57)st=uv.xz;
	vec2 slope=(texture(rock_n,st).rg-.5)*1.76;
	float accent=texture(face,st*.316+vec2(.21,.56)).r;
	float mask=clamp(.55+grain*1.13+(accent-.5)*.95,.32,1.39);
	float rise=smoothstep(-14.,12.,p.y);
	float strata=p.y+sin(.12*p.x+.074*p.z)*.61+.022*p.z+grain*.51;
	float layers=.48*sin(strata*1.49)+.35*sin(.54*strata+.8)+.3*sin(6.7*strata);
	vec3 color=COLOR.rgb;
	float snow=0.;
	if(ice){
		float slope_mask=axis.y*.84+grain*.48+(accent-.5)*.41+rise*.13+.11*slope.y;
		snow=smoothstep(.629,.862,slope_mask);
		float blue_ice=(1.-smoothstep(-10.,2.,p.y))*(.43+.4*grain);
		color=mix(color,vec3(.126,.56,.63),blue_ice);
		color=mix(color,vec3(.698,.80,.936),snow);
		mask=mix(mask,.78+.31*grain,snow);
	}else{
		color=mix(color*.72,color*1.12,rise);
		color=mix(color,vec3(.86,.442,.207),.31*smoothstep(.50,.76,accent+layers*.18));
		mask*=.937+.153*layers;
	}
	vec3 n=relief(NORMAL,VERTEX,st,slope*(1.-snow*.75));
	float base=smoothstep(-16.,-11.,p.y);
	ALBEDO=color*mask*(.68+.32*base);
	NORMAL=n;
	ROUGHNESS=.906-.23*snow;
	SPECULAR=.16;
	EMISSION=color*(mist*.095+.041)+mist*.054*(1.-base);
}
