shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://art/surface/finish.gdshaderinc"

// Local metres keep the knit attached to each articulated section.
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grip : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grip_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bounce : source_color=vec3(.69,.82,1.);
varying vec3 local;
varying vec3 axis;
void vertex(){
	local=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float v=max(tint.r,max(tint.g,tint.b));
	float c=v-min(tint.r,min(tint.g,tint.b));
	float shell=smoothstep(.42,.64,v)*(1.-smoothstep(.15,.43,c));
	float piping=smoothstep(.37,.68,v)*smoothstep(.31,.52,c);
	float leather=1.-smoothstep(.13,.162,v);
	float pad=smoothstep(.236,.265,v)*(1.-smoothstep(.34,.44,v));
	float skin=max(leather,pad);
	// The bias-cut textile is visible in the shade, particularly on the
	// thumb gusset. Soft transition between axial projections at the joints.
	vec3 weights=pow(abs(axis),vec3(3.));
	weights/=max(.0001,dot(weights,vec3(1.)));
	vec2 u=local.xz;
	vec2 w=local.yz;
	vec2 z=local.xy;
	mat2 bias=mat2(vec2(.83,.557),vec2(-.557,.83));
	vec2 st=bias*vec2(local.x+.76*local.y,local.z-.52*local.y);
	vec2 uv=st/.19;
	vec2 pad_uv=st/.149;
	float silk=texture(weave,uv).g-.669;
	float hide=texture(grip,pad_uv).g-.574;
	vec2 cotton=(texture(weave_n,uv).rg-vec2(.501,.505))*4.2;
	vec2 rubber=(texture(grip_n,pad_uv).rg-vec2(.474,.497))*3.25;
	// Embossed grip dots and ripstop ribs fade continuously below pixel size.
	float density=length(fwidth(st));
	float detail=1.-smoothstep(.00068,.0029,density);
	vec2 cell=st/.0038;
	vec2 grid=fract(cell)-.5;
	float dot_mask=(1.-smoothstep(.17,.37,length(grid)))*detail*pad;
	float rib=(1.-smoothstep(.02,.13,min(abs(grid.x),abs(grid.y))))*detail;
	float fleece=(1.-skin)*(1.-shell);
	vec2 d=mix(cotton,rubber,skin)+grid*dot_mask*.58;
	vec3 normal=relief(NORMAL,VERTEX,st,d*(1.-shell*.88));
	// Larger-scale leather grain is independent of the knit direction.
	float mottling=(texture(grip,u/.086).g*weights.y+texture(grip,w/.086).g*weights.x+texture(grip,z/.086).g*weights.z)-.574;
	vec3 albedo=tint*(.85+silk*2.35*fleece+hide*1.7*skin+mottling*.65);
	albedo*=1.-rib*.124*fleece-.24*dot_mask;
	float seam=smoothstep(.0012,.0038,abs(local.y))*.038;
	float grazing=1.-clamp(dot(normal,VIEW),0.,1.);
	vec3 reflection=reflect(-VIEW,normal);
	float sky=smoothstep(-.35,.76,reflection.y);
	float band=exp(-abs(reflection.y-.43)*11.);
	vec3 cool=mix(vec3(.64,.8,1.),bounce,.45);
	vec3 sheen=cool*(.042+.096*sky+.13*band);
	float edge=grazing*grazing;
	ALBEDO=max(vec3(.008),albedo);
	NORMAL=normal;
	ROUGHNESS=clamp(.65-.23*skin-.36*shell+.17*hide+.08*dot_mask,.24,.8);
	SPECULAR=.26+.12*skin+.16*shell;
	METALLIC=.19*shell;
	EMISSION=albedo*(.13+.083*piping)+sheen*(.18+.41*skin+.7*edge+.36*shell)+cool*(.14*edge+.018*fleece+seam*.25);
}
