shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// The skyline is broken into small tinted panes. Illumination is stable in
// world space so the streets remain legible as the camera moves past them.
uniform float night = 0.0;
varying vec3 world_pos;
varying vec3 norm;
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 uv=vec2(dot(world_pos.xz,normalize(norm.zx*vec2(1.,-1.)+vec2(.0001))),world_pos.y);
	vec2 p=uv/vec2(2.15,3.55);
	vec2 aa=clamp(fwidth(p)*.58,.001,.44);
	vec2 cell=floor(p);
	vec2 inside=fract(p);
	float unit=hash(cell);
	float partition=smoothstep(.011-aa.x,.025+aa.x,abs(inside.x-.5));
	float mullion=smoothstep(.018-aa.x,.025+aa.x,min(inside.x,1.-inside.x));
	float bright=step(.73,unit)*(1.-smoothstep(.31,.53,aa.x));
	float lamp=smoothstep(.42-aa.y,.48+aa.y,inside.y)*(1.-smoothstep(.90-aa.y,.98+aa.y,inside.y));
	float shade=hash(vec2(cell.x,71.));
	vec3 window=COLOR.rgb*(.54+.24*shade+.22*unit)+vec3(.005,.031,.064);
	window*=.48+.38*mullion+.14*partition;
	vec3 cyan=vec3(.13,.41,.71);
	vec3 gold=vec3(1.,.51,.19);
	vec3 glow=mix(cyan,gold,step(.86,unit))*bright*lamp*partition*mullion;
	ALBEDO=window;
	EMISSION=glow*(.17+.77*night);
	ROUGHNESS=.29+.13*shade;
	METALLIC=.19;
	SPECULAR=.16;
}
