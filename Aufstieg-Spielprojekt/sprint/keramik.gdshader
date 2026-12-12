shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
varying vec3 pos;
uniform float grit=1.0;
uniform float gloss=.4;
uniform float fill=.045;
float hash(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec2 uv=vec2(pos.x+pos.z*.733,pos.y+pos.z*.53);
	float near=1.0-smoothstep(.016,.14,length(fwidth(uv)));
	float n=(hash(floor(uv*132.))-.5)*near*.069;
	float vertical=(hash(floor(uv*vec2(38.,1.3)))-.5)*.021;
	vec3 albedo=COLOR.rgb;
	float l=max(albedo.r,max(albedo.g,albedo.b));
	ALBEDO=albedo*(1.+(n+vertical)*grit);
	ROUGHNESS=clamp(.65-(1.-l)*gloss+n*.85,.235,.89);
	METALLIC=.12*(1.-l);
	SPECULAR=.38;
	EMISSION=albedo*fill;
}
