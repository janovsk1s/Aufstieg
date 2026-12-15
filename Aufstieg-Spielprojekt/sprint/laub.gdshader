shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
uniform sampler2D leaf : filter_linear_mipmap,repeat_disable;
uniform sampler2D veins : filter_linear_mipmap,repeat_disable;
void fragment(){
	float mask=texture(leaf,UV).r;
	vec3 tint=texture(veins,UV).rgb;
	vec3 diffuse=COLOR.rgb*(.47+tint.g*1.08);
	// Upward-facing normals approximate the soft light passing through a
	// crown. Open gaps retain a stable silhouette as the mip level changes.
	vec3 up=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
	NORMAL=normalize(NORMAL*.54+up*.76);
	ALBEDO=diffuse;
	ROUGHNESS=.88;
	EMISSION=diffuse*.215;
	ALPHA=mask;
	ALPHA_SCISSOR_THRESHOLD=.29;
	ALPHA_ANTIALIASING_EDGE=.17;
	ALPHA_TEXTURE_COORDINATE=UV*1024.;
}
