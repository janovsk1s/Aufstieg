shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 local;

void vertex(){
	local=VERTEX;
}
void fragment(){
	vec3 ink=COLOR.rgb;
	vec3 col=ink;
	vec2 p=local.xy-vec2(0.,.039);
	float r=length(p);
	// A convex, coated sensor on the front of the central housing.
	if (local.z>1.0 && r<.229){
		vec2 uv=p/.21;
		float t=length(uv);
		float caustic=exp(-19.*abs(t-.74));
		float core=1.-smoothstep(.19,.46,t);
		float ring=exp(-42.*abs(t-.5));
		float reflection=1.-smoothstep(.0,.13,length(uv-vec2(-.37,.46)));
		float rim=1.-smoothstep(.0,.047,length(uv-vec2(.31,-.34)));
		float streak=exp(-35.*abs(uv.y))*(1.-smoothstep(.36,1.,t));
		col=ink*(.19+caustic*.69+core*.61+streak*.67+ring*.44);
		col+=vec3(.99,.97,.92)*(core*.84+reflection*.94+rim*.78+ring*.23);
	}else{
		// Slight falloff at the ends of the long light strips.
		col*=.94+.08*cos(local.y*3.1+local.x*.73);
	}
	ALBEDO=col;
}
