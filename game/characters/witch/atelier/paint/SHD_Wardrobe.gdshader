shader_type canvas_item;
render_mode unshaded;

#include "res://game/characters/witch/atelier/paint/SHD_Light.gdshaderinc"
#include "res://game/characters/witch/atelier/paint/SHD_Blood.gdshaderinc"

varying float emission;
uniform float robe_glow : hint_range(0., 1.) = .45;
uniform float pair_offset;
varying float flask;
uniform vec2 gravity = vec2(0., 1.);
uniform float tilt;
uniform float fluid_clock;

void vertex() {
	// Only the sleeve's moving light is self-lit. Decode before texturing,
	// preserving the caller's opacity and the ordinary CanvasItem layer order.
	emission = float(COLOR.g < .01 && COLOR.r > .5 && COLOR.b > .5);
	flask = float(COLOR.r < .01 && COLOR.g > .5 && COLOR.b > .5);
	if (emission + flask > .5) COLOR.rgb = vec3(1.);
}

void fragment() {
	vec4 lit = illuminate(COLOR);
	if (flask > .5) {
		vec4 liquid = blood_surface(COLOR, gravity, fluid_clock, tilt, robe_glow);
		lit = mix(illuminate(liquid), liquid, robe_glow);
	} else if (emission > .5) {
		// Adjacent unlit / lit cells share the same crop and registration.
		vec4 base = illuminate(texture(TEXTURE, UV - vec2(pair_offset * TEXTURE_PIXEL_SIZE.x, 0.)));
		float peak = max(COLOR.r, max(COLOR.g, COLOR.b));
		lit.rgb = mix(lit.rgb, max(lit.rgb, COLOR.rgb * 1.18), smoothstep(.44, .94, peak));
		float a = mix(base.a, lit.a, robe_glow);
		vec3 rgb = mix(base.rgb * base.a, lit.rgb * lit.a, robe_glow);
		lit = vec4(rgb / max(a, .00001), a);
	}
	COLOR = lit;
}
