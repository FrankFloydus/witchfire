shader_type canvas_item;
render_mode unshaded;
uniform vec2 source;
uniform float energy;
uniform vec3 room = vec3(1.);
uniform vec3 tint = vec3(.042, 1., .48);
instance uniform vec2 origin;
varying vec2 wrist;

void vertex() {
	wrist = origin + VERTEX;
}

void fragment() {
	COLOR.rgb *= room;
	vec2 d = source - wrist;
	float power = 1.65*energy/(1.+dot(d,d)*.000095);
	// The static key and occlusion are already in the bake. Relight the
	// visible ink with the spell only, without painting a second silhouette.
	float edge = max(0., COLOR.a - texture(TEXTURE, UV + normalize(d + .01) * TEXTURE_PIXEL_SIZE * 3.).a);
	vec3 rgb = COLOR.rgb * sqrt(1. + tint * power * 1.56);
	rgb += power * tint * (.024 + .22 * pow(COLOR.r, 4.) + edge * .27);
	COLOR.rgb = mix(COLOR.rgb, min(rgb,vec3(.75))+(1.-exp(-max(rgb-.75,vec3(0.))*3.))*.25, smoothstep(0., .1, energy));
}
