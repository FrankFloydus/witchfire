shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec4 crop;
uniform vec2 extent;
uniform vec3 vein;
uniform float age;
uniform float seed;
uniform float ground = -8.;
varying flat vec3 cut;
varying flat float glint;

vec3 noise3(vec2 p) {
	vec3 a = fract(p.xyx * vec3(13.13, 37.27, 24.79));
	a += dot(a, a.yzx + 33.33);
	return fract((a.xxy + a.yzz) * a.zyx);
}

void vertex() {
	cut = noise3(UV2 + seed);
	vec2 c = (UV2 - .5) * vec2(1., -1.) * extent;
	vec3 local = vec3(VERTEX.xy * extent - c, 0.);
	// A crack runs from the chest to the outside of the silhouette.
	float t = max(0., age - .047 * length(c) - .032 * cut.x);
	vec3 v = vec3(4.5 * c.x + 3.6 * (cut.y - .5), 1.75 + c.y * 2.45 + 4.1 * (cut.x - .5), 5.2 * (cut.z - .48));
	float g = 15.8;
	float impact = sqrt(max(0., v.y * v.y + 2. * g * max(0., c.y - ground)));
	float land = (v.y + impact) / g;
	float flight = min(t, land);
	float bounce = impact * (.17 + .23 * cut.z);
	float hop = clamp(t - land, 0., 2. * bounce / g);
	float h = c.y + flight * (v.y - .5 * g * flight) + hop * (bounce - .5 * g * hop);
	float travel = flight + .52 * hop;
	vec2 plane = c.x * vec2(1., 0.) + v.xz * (1. - exp(-1.75 * travel)) / 1.75;
	float angle = (6. + 19. * cut.z) * travel;
	vec3 axis = normalize(cut - vec3(.51, .42, .61));
	local = local * cos(angle) + cross(axis, local) * sin(angle) + axis * dot(axis, local) * (1. - cos(angle));
	float settle = smoothstep(land, land + .17 + bounce / g, t);
	local.y *= 1. - settle * .78;
	local *= 1. - smoothstep(.72 + cut.y, 1.38 + cut.y * 1.65, t);
	VERTEX = vec3(plane.x, h, plane.y) + local;
	VERTEX.y = max(VERTEX.y, ground + .013 + cut.x * .012);
	glint = pow(abs(cos(angle + cut.x * 6.28)), 8.);
}

void fragment() {
	vec4 paint = texture(atlas, crop.xy + UV * crop.zw);
	if (paint.a < .36) discard;
	float luma = dot(paint.rgb, vec3(.33, .54, .13));
	float rim = 1. - smoothstep(.012, .10, min(min(COLOR.r, COLOR.g), COLOR.b));
	vec3 ice = mix(vec3(.035, .115, .27), vec3(.57, .86, 1.), clamp(1.48 * luma + .3 * cut.x, 0., 1.));
	ice += .23 * vein * cut.z + (.18 + .52 * glint) * vec3(.62, .83, 1.);
	ice += rim * mix(vein, vec3(1.), .69) * (.44 + .55 * glint);
	ice *= 1. - .32 * smoothstep(.39, 1.45, age);
	ALBEDO = OUTPUT_IS_SRGB ? ice : pow(ice, vec3(2.2));
}
