shader_type canvas_item;
render_mode unshaded;
uniform int season=1;
uniform vec4 tint : source_color;
varying float fade;

void vertex(){
	vec4 k=INSTANCE_CUSTOM;
	float t=mod(TIME,1200.);
	float depth=k.a*k.a;
	float fall=season==3 ? -0.023 : .063+depth*.089;
	float q=fract(k.r+t*fall);
	vec2 position=vec2(694.+k.g*943.+sin(q*7.+t*.65+k.b*31.)*(19.+depth*41.)-q*86.,q*949.-21.);
	float size=season==1 ? 2.+depth*9. : 3.+depth*11.;
	fade=(.34+.5*k.b)*smoothstep(688.,837.,position.x)*(1.-smoothstep(.75,.99,q))*smoothstep(0.,.115,q);
	float a=4.*t*(k.b-.5);
	vec2 local=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX;
	if(season==2 || season==4)local.x*=.47;
	VERTEX=position+local*size;
}
void fragment(){
	float r=length(UV-.5)*2.;
	float body=1.-smoothstep(.12,1.,r);
	if(season==3)body=pow(body,3.);
	COLOR=vec4(tint.rgb,body*fade*tint.a);
}
