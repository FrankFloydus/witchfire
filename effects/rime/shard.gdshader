shader_type spatial;
render_mode unshaded;

uniform vec3 vein;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// Broad blue cuts with a dark side and a narrow, chipped white catch.
	float key = dot(normalize(NORMAL), vec3(-.43, .81, .39));
	float face = floor(clamp(.47 + .56 * key, .0, .99) * 5.) * .25;
	float frost = sin(local.y * 119. + local.x * 91. + local.z * 41.);
	float seam = min(min(UV.x, UV.y), 1. - UV.x - UV.y);
	float edge = 1. - smoothstep(.007, .063 + frost * .012, seam);
	float cut = local.y + .56 * local.x - local.z * .72;
	float core = smoothstep(-.46, -.26, cut) * (1. - smoothstep(-.24, .12, cut));
	vec3 ice = mix(vec3(.045,.085,.24), vec3(.71,.95,1.), face);
	ice = mix(ice, vein * (.61 + face * .68), core * .78);
	ice += .23 * step(.972, frost) * core;
	vec3 rim = mix(vec3(.35,.76,1.), vec3(1.34,1.56,1.66), face);
	vec3 color = mix(ice, rim, edge);
	color += vec3(.52,.72,.92) * smoothstep(.23, .48, local.y);
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
}
