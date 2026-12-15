shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

// The environment and the equipment are assembled in batches. The local
// projection stays attached to each piece even when it rotates or is reused.
uniform sampler2D alloy : filter_linear_mipmap,repeat_enable;
uniform sampler2D alloy_n : filter_linear_mipmap,repeat_enable;
uniform sampler2D stone : filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_n : filter_linear_mipmap,repeat_enable;
uniform float grit=1.;
uniform float gloss=.4;
uniform float fill=.045;
uniform float equipment=0.;
uniform float safety_paint=0.;
uniform float night=0.;
uniform vec3 bounce : source_color=vec3(.69,.82,1.);
varying vec2 plane;
varying vec3 local;
varying float plane_id;

void vertex(){
	vec3 n=abs(NORMAL);
	// The tabletop objects are constructed in logical pixels.
	float unit=length(MODEL_MATRIX[0].xyz)<.1?.0037:1.;
	local=VERTEX*unit;
	plane=(n.y>.71)?local.xz:((n.x>n.z)?local.zy:local.xy);
	plane_id=floor(dot(local,NORMAL)*4.);
}
void fragment(){
	vec3 base=COLOR.rgb;
	float v=max(base.r,max(base.g,base.b));
	float chroma=v-min(base.r,min(base.g,base.b));
	float concrete=(1.-equipment)*(1.-smoothstep(.075,.24,chroma))*smoothstep(.44,.84,v);
	float metal=(1.-smoothstep(.33,.56,v))*(1.-concrete);
	vec2 uv=plane/mix(2.94,1.04,equipment)+fract(plane_id*vec2(.127,.717));
	float fade=1.-smoothstep(.012,.095,length(fwidth(uv)));
	float coat=texture(alloy,uv).r-.284;
	vec2 scratches=texture(alloy_n,uv).rg-.5;
	float cement=texture(stone,uv).g-.601;
	vec2 pores=texture(stone_n,uv).rg-.5;
	float chip=smoothstep(.102,.244,coat)*fade;
	vec2 slope=mix(scratches*4.25,pores*3.1,concrete)*grit;
	float texture_value=mix(coat*.87,cement*1.73,concrete);
	vec2 cell=plane/mix(vec2(3.2,2.1),vec2(.61,.456),equipment);
	vec2 aa=clamp(fwidth(cell)*.56,vec2(.0001),vec2(.45));
	vec2 edge=abs(fract(cell+.5)-.5);
	float gap=max(stripe_at(edge.x,.0022,aa.x),stripe_at(edge.y,.0028,aa.y))*fade;
	float rim=max(stripe_at(edge.x-.004,.0015,aa.x),stripe_at(edge.y-.005,.002,aa.y))*fade;
	float variation=cell_hash(floor(cell)+plane_id);
	float panel=(1.-smoothstep(.03,.07,aa.x+aa.y))*(variation-.5)*.064;
	vec3 albedo=base*(.78+texture_value*grit+panel+equipment*.061);
	albedo*=1.-gap*(.38+.17*equipment);
	albedo+=vec3(.078,.087,.094)*rim;
	albedo=mix(albedo,vec3(.46,.48,.51),chip*(.18+equipment*.29));
	// Angular highlights and cool ambient fill on shadowed down-facing trim.
	vec3 n=relief(NORMAL,VERTEX,uv,slope);
	vec3 world_n=mat3(INV_VIEW_MATRIX)*n;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float facing=clamp(dot(n,VIEW),0.,1.);
	float fresnel=pow(1.-facing,3.);
	float sky_mask=smoothstep(-.32,.84,ray.y);
	float strip=(1.-smoothstep(.016,.14,abs(ray.y-.42)))*smoothstep(-.4,.84,ray.x);
	float horizon=1.-smoothstep(.0,.32,abs(ray.y-.04));
	vec3 shine=bounce*(.24*sky_mask+.15*horizon);
	shine+=vec3(.76,.87,1.)*strip*.27;
	float ceramic=(1.-concrete)*(.29+.27*metal+equipment*.31);
	float sheen=ceramic*(.14+.59*fresnel+.25*gloss);
	float occlusion=.81+.19*smoothstep(-.91,.54,world_n.y);
	ALBEDO=max(vec3(.006),albedo*occlusion);
	NORMAL=n;
	METALLIC=clamp(.05+.33*metal+.19*chip-concrete*.047,.0,.65);
	ROUGHNESS=clamp(.56+.26*concrete-.28*gloss-.11*equipment+coat*1.31+gap*.28,.23,.91);
	SPECULAR=.32+.12*equipment;
	float reflective=safety_paint*smoothstep(.22,.61,chroma);
	EMISSION=albedo*(fill*.79+.028*night)+shine*sheen*occlusion+base*reflective*.35;
}
