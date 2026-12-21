shader_type spatial;
render_mode unshaded;

uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
uniform vec3 vein;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

float bubbles(vec2 q) {
	// Elongated pockets trapped along the freezing direction.
	vec2 grid = q * vec2(108., 41.);
	vec2 cell = floor(grid);
	float seed = fract(sin(dot(cell, vec2(43.1, 17.7))) * 4219.77);
	vec2 local = fract(grid) - vec2(.37 + .31 * seed, .34 + .30 * seed);
	return step(.67, seed) * (1. - smoothstep(.10,.31, length(local)));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(max(.0, 1. - abs(dot(VIEW, n))), 1.45);
	float light = dot(n, vec3(-.42,.83,.31));
	float sky = clamp(.45 + .62 * light, .0, 1.);
	// Break up the mineral planes with painted flurries at two scales.
	vec2 st = vec2(p.x + .68*p.z, p.y);
	vec4 broad = texture(surge, (vec2(1.,1.) + .5 + st * vec2(1.8,.59)) / vec2(4.,3.));
	vec4 fine = texture(surge, (vec2(2.,1.) + fract(st * vec2(5.,2.1))) / vec2(4.,3.));
	float milk = broad.a * broad.g + .32 * fine.a * fine.g;
	float band = sin((p.x - .38*p.z) * 210. + 2.4 * milk + p.y * 8.);
	float cuts = sin(p.y * 37. + 6. * p.z + 2. * milk);
	float grain = .5 + .31 * band + .19 * cuts;
	float y = p.y + .54 * p.z + .071 * milk + .012 * grain;
	float crack = abs(y + .6 * p.x + .95 * abs(p.x + p.z - .05));
	float split = abs(y - .25 + 1.42 * p.x - .36 * p.z);
	float veins = 1. - smoothstep(.002, .012, min(crack, split));
	float air = bubbles(vec2(p.x - .7*p.z, p.y));
	float hoar = smoothstep(.45, .96, rim + .22 * grain);
	float tip = smoothstep(.17, .78, p.y);
	// Most of the visible mass at a distance is the rough rear face.
	// Keep it in blue shadow to separate the tip from the powder wake.
	vec3 blue = mix(vec3(.032,.16,.34), vec3(.32,.80,.99), sky);
	blue = mix(blue, vein, .13 * (1. - sky));
	blue += vec3(.12,.21,.23) * grain * (.5 + milk);
	vec3 ice = mix(blue, vec3(.79,.95,1.), clamp(.39 * milk + .3 * rim, .0, 1.));
	vec3 snow = mix(vec3(.38,.72,.95), vec3(1.,1.14,1.21), .46 * sky + .54 * grain);
	ice = mix(ice, snow, hoar);
	float rear = 1. - smoothstep(-.47, -.11, p.y);
	ice *= mix(vec3(.64,.81,.9), vec3(.24,.41,.62), rear);
	ice = mix(ice, vec3(.76,.97,1.06), max(veins, max(.67 * air, smoothstep(.92,1.,grain) * sky)));
	ice = mix(ice, vec3(.92,1.1,1.2), tip);
	ALBEDO = OUTPUT_IS_SRGB ? ice : pow(ice, vec3(2.2));
}
