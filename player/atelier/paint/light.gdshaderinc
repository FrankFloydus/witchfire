uniform bool classic = false;
uniform vec3 ambient = vec3(.43, .452, .525);
uniform vec3 light_energy = vec3(0.);

vec4 illuminate(vec4 ink) {
	vec3 lit = ink.rgb * sqrt(ambient + light_energy);
	lit = min(lit, vec3(.72)) + (1. - exp(-max(lit - .72, vec3(0.)) * 3.)) * .28;
	if (classic) {
		float value = dot(lit, vec3(.25, .65, .10));
		lit += .45 * (floor(16. * value + .5) / 16. - value);
	}
	return vec4(lit, ink.a);
}
