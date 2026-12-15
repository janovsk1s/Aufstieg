shader_type spatial;
render_mode unshaded;
uniform sampler2D print_map : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 bounce : source_color=vec3(.69,.82,1.);
uniform float night=.0;
// Glazed display, flush panel joins and very fine LED louvers. All pitch
// detail fades before it becomes smaller than a pixel.
void fragment(){
	vec3 image=texture(print_map,UV).rgb;
	vec2 panel=fract(UV*2.);
	vec2 edge=min(panel,1.-panel);
	vec2 pixel=abs(fwidth(UV*2.));
	vec2 gap=abs(fract(panel*vec2(4.,6.)+.5)-.5);
	float seal=(1.-smoothstep(.0,.009,min(gap.x,gap.y)))*(1.-smoothstep(.001,.006,length(pixel)));
	float grille=(.5+.5*cos(panel.y*1420.))*(1.-smoothstep(.001,.004,pixel.y));
	float angle=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float fresnel=angle*angle;
	float highlight=1.-smoothstep(.0,.17,abs(panel.y-.83+panel.x*.14));
	float rim=smoothstep(.017,.051,min(edge.x,edge.y));
	image*=vec3(.91,.934,.957)*(.85+.15*rim)*(1.-.085*grille-.26*seal);
	image+=bounce*(.018+fresnel*.14+highlight*.065);
	ALBEDO=image*(1.-night*.21);
}
