shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform float strength = 0.66;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0),2.0);
	float scan = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.86);
	ALBEDO = COLOR.rgb + vec3(0.1,0.28,0.24) * rim;
	ALPHA = strength * (0.32 + rim * 0.44 + scan * 0.23);
}
