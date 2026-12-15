shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float clock;
uniform float travel;
uniform int season=1;
uniform vec4 tint : source_color;
varying float fade;

void vertex(){
	vec4 k=INSTANCE_CUSTOM;
	float d=fract(k.b-(travel+clock*.75)/36.);
	float z=1.5+36.*d;
	vec2 grid=(k.xy-.5)*vec2(68.,37.);
	float speed=season==3 ? -0.58 : 2.43;
	grid.y=mod(grid.y-clock*speed*(.67+k.a*.69)+18.5,37.)-18.5;
	grid.x+=sin(clock*1.07+k.z*15.3)*(1.03+k.a);
	float size=.042+.088*k.a;
	if(season!=1)size*=1.53;
	vec2 off=VERTEX.xy*size;
	off.y*=1.+.54*k.a;
	float angle=clock*(k.r-.4)*2.65;
	if(season==2 || season==4)off=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*vec2(off.x*.44,off.y);
	VERTEX=vec3(grid+off,-z);
	// The vanishing point and all warning markers stay clear.
	float edge=smoothstep(.27,.69,length(grid/z));
	fade=(.36+.51*k.g)*edge*smoothstep(.025,.25,d)*(1.-smoothstep(.75,1.,d));
	if(season!=1)fade*=step(.76,k.b);
}
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=tint.rgb;
	ALPHA=(1.-smoothstep(.21,1.,r))*fade*tint.a;
}
