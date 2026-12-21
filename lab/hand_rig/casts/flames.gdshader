shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://game/characters/witch/hands/materials/SHD_LegacyHand_Materials_Fire.gdshaderinc"

// The original fire atlas follows the five animated nails in wrist space.
uniform vec2 nails[5];
uniform vec2 source;
uniform float clock;
uniform float heat;
uniform float channel;
uniform vec3 tint = vec3(.042, 1., .48);

float lick(vec2 p, int finger, vec2 span, float bend, float phase) {
	vec2 tip = nails[finger];
	vec2 q = (p - tip + normalize(tip) * 24.) * vec2(1., -1.) / (span * (.43 + .64 * sqrt(heat)));
	q.x -= q.y * (bend + .10 * sin(clock * 11. + phase + q.y * 4.));
	q.y *= 1. + .065 * sin(clock * 17. + phase);
	return flame(q, clock * 15. - 2. + phase);
}

void fragment() {
	vec2 p = UV * vec2(800.,840.) - vec2(400.,550.);
	float tongues = lick(p, 0, vec2(99.,103.),.67,3.) + lick(p, 1, vec2(103.,142.),.27,0.)
		+ lick(p, 2, vec2(91.,96.),.73,5.) + lick(p, 3, vec2(107.,122.),.34,7.)
		+ lick(p, 4, vec2(87.,104.),.12,2.);
	float a = clamp(tongues * (1.-.82*channel), 0., 1.3);
	vec2 d = (p - source) / vec2(148.,142.);
	float haze = .172 * exp(-dot(d,d)*1.74);
	float glow = smoothstep(.0,.32,heat) * (.63+.37*heat);
	COLOR = vec4(glow * (tint * (haze+1.27*a)+.33*a*a), glow*.75*a);
}
