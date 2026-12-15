// The same edge filter is used on the asphalt, expansion joints and insets.
// Distances here are in metres, not screen pixels.
float stripe_at(float d, float half_width, float aa) {
	return 1.0 - smoothstep(max(0.0, half_width - aa), half_width + aa, abs(d));
}
float repeat_dist(float p, float period) {
	return abs(mod(p + 0.5 * period, period) - 0.5 * period);
}
float cell_hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
float field(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0)), f.x), f.y);
}
// Cotangent frame for the generated meshes. Use local derivatives so that
// bends, animated components and the mirrored glove keep their own grain.
vec3 relief(vec3 n, vec3 point, vec2 st, vec2 slope) {
	vec3 a = cross(dFdy(point), n);
	vec3 b = cross(n, dFdx(point));
	vec2 x = dFdx(st);
	vec2 y = dFdy(st);
	vec3 t = a * x.x + b * y.x;
	vec3 s = a * x.y + b * y.y;
	float scale = inversesqrt(max(max(dot(t,t), dot(s,s)), 1.0e-18));
	return normalize(n + (t * slope.x - s * slope.y) * scale);
}
