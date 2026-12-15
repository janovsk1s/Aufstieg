shader_type canvas_item;
render_mode unshaded;

// The instrument is drawn at the resolution of the HUD, including in
// fullscreen with the 3D resolution capped. All distances are radial.
uniform float fraction : hint_range(0.,1.)=1.;
uniform bool timed=false;
uniform bool focus=false;
uniform bool rush=false;
uniform bool urgent=false;
uniform bool passed=false;
uniform float hit=0.;
const vec3 LIME=vec3(.817,1.,.112);
const vec3 ICE=vec3(.353,.944,1.);
const vec3 MINT=vec3(.394,1.,.754);

float band(float x,float centre,float width,float aa){
	return 1.-smoothstep(width-aa,width+aa,abs(x-centre));
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float aa=max(fwidth(r)*.61,.0003);
	float theta=fract(atan(p.x,-p.y+.00001)/TAU+1.);
	float t=clamp(fraction,.0,1.);
	vec3 accent=urgent?vec3(1.,.434,.274):LIME;
	if(rush && !urgent)accent=ICE;
	if(!timed)accent=ICE;
	if(passed)accent=MINT;
	accent=mix(accent,MINT,hit);
	vec3 ink=mix(vec3(.023,.054,.099),vec3(.063,.141,.217),clamp(.52-.57*p.y,.0,1.));
	if(focus)ink=vec3(.055,.078,.117);
	float edge=smoothstep(.72,1.,r);
	float glow=1.-smoothstep(.0,.153,abs(r-.977));
	float fill=timed?1.-smoothstep(t-aa*.44,t+aa*.44,theta):1.;
	ink*=1.-edge*.35;
	ink+=MINT*edge*edge*hit*.37;
	ink+=accent*glow*glow*fill*(timed?.083:.034);
	ink+=vec3(.15,.193,.247)*band(r,.966,.0022,aa);
	// A sixty-division scale and a hard travelling tip. No movement
	// behind the digits and no flashing as the remaining time runs out.
	float mark=abs(fract(theta*60.+.5)-.5);
	float major=abs(fract(theta*12.+.5)-.5);
	float tick=band(mark,0.,.030,aa*6.)*band(r,.935,.008,aa);
	tick=max(tick,band(major,0.,.007,aa*1.6)*band(r,.924,.019,aa));
	ink+=mix(vec3(.19,.254,.32),accent*.61,fill*.73)*tick;
	ink=mix(ink,vec3(.166,.229,.314),band(r,.983,.010,aa));
	ink=mix(ink,accent,band(r,.983,timed?.010:.0042,aa)*fill);
	if(timed){
		vec2 tip=vec2(sin(t*TAU),-cos(t*TAU))*.964;
		ink=mix(ink,vec3(1.),1.-smoothstep(.014-aa,.014+aa,distance(p,tip)));
	}
	COLOR=vec4(ink,1.-smoothstep(1.-aa*2.,1.,r));
}
