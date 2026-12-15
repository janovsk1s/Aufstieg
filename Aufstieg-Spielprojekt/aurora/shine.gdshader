shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 ink : source_color;
uniform float stretch=1.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}
void fragment(){
	vec2 v=(UV-.5)*2.;
	float d=length(v);
	float halo=pow(max(0.,1.-d),3.);
	float flare=exp(-19.*abs(v.y))*pow(max(0.,1.-abs(v.x)),3.);
	ALBEDO=ink;
	ALPHA=halo*.64+flare*.55*stretch;
}
