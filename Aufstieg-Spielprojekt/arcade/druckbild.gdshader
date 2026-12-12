shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec3 picture=texture(TEXTURE,UV).rgb;
	vec2 paper=FRAGCOORD.xy*.83;
	float grain=sin((paper.x+paper.y)*1.1)*cos((paper.y-paper.x)*1.1);
	float density=dot(picture,vec3(.27,.58,.15));
	vec3 ink=mix(vec3(.09,.10,.135),vec3(.995,.954,.83),smoothstep(.07,.82,density+.12*grain));
	COLOR=vec4(ink,1.);
}
