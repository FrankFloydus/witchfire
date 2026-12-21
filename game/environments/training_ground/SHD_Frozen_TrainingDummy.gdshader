shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;

// Per-effigy overlay in mesh coordinates, so the frost follows hit recoil.
uniform vec3 origin;
uniform vec3 vein;
uniform float cover;
uniform float fracture;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

// Like the Rimebind actors, separate facets at the two nearest cell centres.
vec2 plates(vec2 p) {
	vec2 nearest = vec2(9.);
	float value = 0.;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 off = vec2(float(x), float(y));
			vec3 hash = fract((floor(p) + off).xyx * vec3(.1031, .11369, .13787));
			hash += dot(hash, hash.yzx + 33.33);
			vec2 jitter = fract((hash.xx + hash.yz) * hash.zy);
			vec2 d = off + .13 + .74 * jitter - fract(p);
			float r = dot(d, d);
			if (r < nearest.x) {
				nearest = vec2(r, nearest.x);
				value = jitter.x;
			} else {
				nearest.y = min(nearest.y, r);
			}
		}
	}
	return vec2(value, nearest.y - nearest.x);
}

void fragment() {
	vec2 p = local.xy + local.z * vec2(.68, -.42);
	p += p.yx * vec2(.28, -.17) + origin.xy;
	vec2 fleck = abs(fract((p.yx + p * vec2(.37, -.27)) * vec2(14., 11.)) - .5) - .25;
	vec2 plate = plates(p * vec2(6., 4.7) + .29 * fleck + .04 * sin(p.yx * 45.));
	float edge = distance(local, origin) + .16 * (plate.x - .5);
	float reach = length(abs(origin - vec3(0., 1., 0.)) + vec3(.54, 1., .3));
	float spread = cover * (reach + .2) - edge;
	float front = 1. - smoothstep(.025, .14, abs(spread - .07));
	float seam = 1. - smoothstep(.012, .05 + .08 * fracture, plate.y);
	float rim = 1. - smoothstep(.04, .62, dot(NORMAL, VIEW));
	float plane = max(0., dot(NORMAL, vec3(-.43, .81, .39)));
	float tone = dot(COLOR.rgb, vec3(.36, .51, .13));
	// Keep the black stitching and the concentric chalk rings legible in ice.
	if (COLOR.a < .5) {
		float r = length(local.xy - vec2(0., 1.35));
		tone = ((r > .055 && r < .107) || (r > .157 && r < .204)) ? 1. : .04;
	}
	float light = .025 + .54 * tone + .31 * plane + .31 * plate.x + .14 * fleck.y;
	vec3 ice = mix(vec3(.025, .08, .21), vec3(.57, .92, 1.), light);
	ice += vec3(.38, .44, .48) * smoothstep(.72, .87, light);
	ice += rim * (vec3(.48, .54, .58) + .22 * vein);
	ice += seam * (.34 + .58 * fracture) * mix(vein, vec3(1.), .39) + front * vein * .55;
	ALBEDO = OUTPUT_IS_SRGB ? ice : pow(ice, vec3(2.2));
	ALPHA = .92 * smoothstep(0., .13, spread) * smoothstep(0., .05, cover);
}
