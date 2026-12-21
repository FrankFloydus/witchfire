// Lighting from the WebGL prototype, evaluated in painted (display) RGB.
// Keep source textures untagged. Only convert to linear at the Godot output.
uniform vec4 points[23];
uniform vec3 radiance[23];
uniform float clock;
uniform bool classic = false;
uniform bool use_point = false;
varying vec3 pos;

vec3 choir_output(vec3 c) {
	c = clamp(c, vec3(0.), vec3(1.));
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(.04045), c));
}

vec3 illuminate(vec3 color, vec3 n, float sheen, float gloss, float ambient, vec3 eye) {
	if (points[0].w <= 0.) return color * (.65 + n.y*.12);
	vec3 v = normalize(eye - pos);
	vec3 lit = vec3(.048,.080,.131) * ambient * (.87 + .28*n.y);
	vec3 reflection = vec3(0.);
	for(int i=0; i<23; i++){
		vec3 l = points[i].xyz - pos;
		float sq = dot(l,l), reach = points[i].w;
		if (sq >= reach * reach) continue;
		float attenuation = 1. - sq/(reach*reach);
		vec3 strength = radiance[i]*attenuation*attenuation/(1. + .64*sq);
		vec3 dir = l * inversesqrt(sq+.0001);
		float wrap = max(0., (dot(n,dir)+.18)/1.18);
		lit += strength * wrap;
		vec3 h = normalize(dir + v);
		reflection += pow(max(.0,dot(n,h)),gloss) * strength * wrap;
	}
	return color * sqrt(lit) + min(vec3(.56), reflection * sheen);
}

vec3 haze(vec3 col, vec3 eye) {
	float d = distance(pos,eye);
	float k = smoothstep(3.,25.,d);
	float vapour = max(0., 1. - pos.y*1.65) * min(1., d*.27);
	float f = .5 + .3*sin(pos.x*1.32+clock*.45+pos.z*.92) + .2*sin(2.4*pos.z-clock*.64);
	return mix(col, vec3(.045,.088,.123), k) + vec3(.042,.083,.101) * (vapour*f + .5*k);
}
