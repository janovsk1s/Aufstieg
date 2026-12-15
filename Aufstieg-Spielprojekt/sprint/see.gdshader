shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sky_plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 tint;
uniform bool ice=false;
varying vec3 p;
void vertex(){
	p=VERTEX;
}
void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(p,1.)).xyz);
	float f=pow(1.-clamp(eye.y,.0,1.),3.);
	vec2 s=texture(ripples,p.xz*vec2(.047,.19)).rg-.5;
	s+=texture(ripples,p.zx*vec2(.21,.11)).gr*.37-.185;
	float angle=atan(-eye.x,eye.z+.001);
	float u=.5+.618*angle/(1.+abs(angle)*.375);
	vec2 uv=vec2(u,.606-.76*eye.y)+s*.104;
	vec3 reflection=textureLod(sky_plate,uv,1.55).rgb;
	vec3 water=mix(vec3(.006,.17,.233),vec3(.06,.69,.66),.48+dot(s,vec2(.27,.44)));
	if(ice)water*=vec3(.89,.46,.91);
	ALBEDO=mix(water,reflection,.19+.76*f)*tint;
}
