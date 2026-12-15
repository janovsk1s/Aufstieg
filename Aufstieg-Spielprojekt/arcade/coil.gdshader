shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform bool hot=false;
uniform float intensity=.6;
uniform float spin=0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=local.xy/103.;
	float r=length(p);
	float a=atan(p.y,p.x+.0001);
	vec3 c=hot?vec3(1.,.139,.034):vec3(.069,.954,1.);
	float fresnel=pow(clamp(r,.0,1.),3.);
	float ring=exp(-abs(r-.76)*73.);
	float charge=exp(-abs(r-.48-.037*sin(a*8.+spin*9.))*36.);
	float filaments=pow(abs(sin(a*11.+spin*2.+r*7.)),12.)*exp(-abs(r-.53)*8.);
	float cut=1.-smoothstep(.033,.077,abs(r-.909));
	vec3 col=vec3(.014,.028,.071)+vec3(.047,.154,.191)*fresnel;
	col+=c*intensity*(.72*ring+charge+.46*filaments+exp(-3.3*r*r));
	col+=vec3(.81,1.,1.)*(exp(-r*r*14.)+.22*cut+ring*.43);
	col+=vec3(.60,.83,.97)*exp(-length((p-vec2(-.34,.5))*vec2(1.,2.))*6.);
	ALBEDO=col;
}
