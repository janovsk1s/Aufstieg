shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform float drift_time;
uniform float velocity;
uniform vec3 camera_pos;

void vertex(){
	vec3 v=MODEL_MATRIX[3].xyz;
	v+=vec3(sin(drift_time*.55+v.x)*.34+drift_time*.34,-drift_time*(.9+.3*fract(v.z)),drift_time*.17);
	v=camera_pos+mod(v-camera_pos+vec3(27.,14.,43.),vec3(54.,28.,47.))-vec3(27.,14.,43.);
	vec3 cam=(VIEW_MATRIX*vec4(v,1.)).xyz;
	float r=.012+.023*fract(v.x*.002+INSTANCE_CUSTOM.x);
	float scale=1.+velocity*smoothstep(.09,.5,length(cam.xy)/max(1.,-cam.z))*4.;
	float ang=atan(cam.y,cam.x+.0001);
	vec2 axis=vec2(cos(ang),sin(ang));
	cam.xy+=r*(axis*VERTEX.x*scale+vec2(-axis.y,axis.x)*VERTEX.y);
	POSITION=PROJECTION_MATRIX*vec4(cam,1.);
	COLOR.a=smoothstep(1.,6.,-cam.z)*(1.-smoothstep(31.,43.,-cam.z));
}
void fragment(){
	ALBEDO=vec3(.77,.9,1.);
	ALPHA=(1.-smoothstep(.09,.5,length(UV-.5)))*COLOR.a*.77;
}
