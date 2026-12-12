shader_type canvas_item;
render_mode unshaded;

// Mild, edge-limited sharpening only for enlarged painted backgrounds.
// Text and live 3D are drawn separately at the output resolution.
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec4 source=texture(TEXTURE,UV);
	vec3 north=texture(TEXTURE,UV+vec2(0.,-px.y)).rgb;
	vec3 south=texture(TEXTURE,UV+vec2(0.,px.y)).rgb;
	vec3 west=texture(TEXTURE,UV+vec2(-px.x,0.)).rgb;
	vec3 east=texture(TEXTURE,UV+vec2(px.x,0.)).rgb;
	vec3 lo=min(source.rgb,min(min(north,south),min(west,east)));
	vec3 hi=max(source.rgb,max(max(north,south),max(west,east)));
	vec3 edge=source.rgb-(north+south+west+east)*.25;
	vec3 fine=clamp(source.rgb+.58*edge,lo-.018,hi+.018);
	COLOR=vec4(clamp(fine,0.,1.),source.a)*tint;
}
