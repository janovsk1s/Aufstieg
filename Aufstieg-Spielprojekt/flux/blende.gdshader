shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 uv=UV;
	float side=1.0-smoothstep(.22,.62,uv.x+(.50-uv.y)*.055);
	float base=smoothstep(.59,.82,uv.y);
	float top=1.0-smoothstep(.0,.25,uv.y);
	float opacity=max(max(.95*side,base),.43*top);
	vec3 ink=mix(vec3(.026,.036,.078),vec3(.066,.075,.121),uv.y);
	COLOR=vec4(ink,opacity);
}
