shader_type canvas_item;
render_mode unshaded;
uniform bool focus=false;
void fragment(){
	vec2 uv=UV;
	float edge=.55-.104*uv.y;
	float a=1.-smoothstep(edge-.155,edge+.205,uv.x);
	vec3 ink=mix(vec3(.016,.043,.09),vec3(.045,.127,.20),.97-uv.y);
	ink+=vec3(.08,.27,.25)*exp(-9.*distance(vec2(.02,.56),uv));
	if(focus){ink=vec3(.046,.075,.113);a=1.;}
	COLOR=vec4(ink,.98*a+.061);
}
