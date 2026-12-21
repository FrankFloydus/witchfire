shader_type canvas_item;
render_mode unshaded;

uniform bool right_hand = false;
uniform bool gloved = false;
uniform vec3 cast_tint = vec3(0.);
uniform float cast_light = 0.;
uniform sampler2D glove_art : source_color, filter_linear, repeat_disable;
uniform vec4 glove_cell = vec4(0.,0.,1.,1.);
#include "res://game/characters/witch/atelier/paint/SHD_Gloves.gdshaderinc"
uniform float sleeve_shadow_strength : hint_range(0., 1.) = .26;
uniform sampler2D sleeve_page : filter_linear, repeat_disable;
uniform vec4 sleeve_region = vec4(0.);
uniform vec3 sleeve_x = vec3(0.);
uniform vec3 sleeve_y = vec3(0.);
varying vec2 sleeve_px;
uniform bool opening = false;
uniform vec3 wrist_bend = vec3(0.);
uniform bool hook = false;
uniform float arm_extra = 0.;
uniform int joint_count = 0;
uniform vec4 pivots[5];
uniform vec3 tips[5];
uniform vec4 rotations[5];
#include "res://game/characters/witch/atelier/paint/SHD_Light.gdshaderinc"

#include "res://game/characters/witch/atelier/paint/SHD_PoseData.gdshaderinc"

void vertex() {
	// Leave room for the moving nails outside the painted rectangle.
	vec2 margin = (UV * 2.0 - 1.0) * 36.0;
	margin.y += UV.y * arm_extra;
	margin.x += (right_hand ? UV.x : UV.x - 1.) * .57 * arm_extra;
	VERTEX += margin;
	UV += margin * TEXTURE_PIXEL_SIZE;
	// Both fits already include handedness. Use the original sprite coordinates.
	vec3 pixel = vec3(UV / TEXTURE_PIXEL_SIZE, 1.);
	sleeve_px = vec2(dot(pixel, sleeve_x), dot(pixel, sleeve_y));
}

float cloth_alpha(vec2 p) {
	vec2 texel = clamp(p, vec2(.5), sleeve_region.zw - .5);
	vec2 uv = (sleeve_region.xy + texel) / vec2(textureSize(sleeve_page, 0));
	return step(0., p.y) * textureLod(sleeve_page, uv, 0.).a;
}

float sleeve_shadow(float stride) {
	// Look down the fabric for up to three screen pixels beyond its upper edge.
	if (sleeve_px.x < 0. || sleeve_px.x >= sleeve_region.z ||
			sleeve_px.y < -3. * stride || sleeve_px.y >= sleeve_region.w) {
		return 0.;
	}
	vec2 down = vec2(0., stride);
	float cover = cloth_alpha(sleeve_px);
	if (cover >= .99) {
		return 0.;
	}
	float nearby = .5 * cloth_alpha(sleeve_px + down * .8)
			+ .33 * cloth_alpha(sleeve_px + down * 1.7)
			+ .17 * cloth_alpha(sleeve_px + down * 2.8);
	return sleeve_shadow_strength * max(0., nearby - cover);
}

vec2 unrotate(vec2 p, vec2 pivot, vec2 cs) {
	vec2 d = p - pivot;
	return pivot + vec2(dot(cs, d), cs.x * d.y - cs.y * d.x);
}

vec2 skin_uv(vec2 p, vec2 size) {
	if (right_hand) {
		p.x = size.x - p.x;
	}
	return p / size;
}

vec4 read_skin(vec4 ink, vec2 p, vec2 size) {
	if (min(p.x, p.y) < 0.0 || p.x >= size.x || p.y >= size.y) {
		return vec4(0.);
	}
	// Both wrists share the same left painting. p is already in its local
	// space, including the finger joints and palm opening motion.
	vec2 uv = p / size;
	if (gloved && !wraps && ink.a > 0.) {
		ink.rgb = fingerless(ink.rgb, p * .5);
	} else if (wraps && gloved && uv.y - uv.x < .56) {
		vec4 gear = texture(glove_art, (glove_cell.xy + uv) / glove_cell.zw);
		// Isolate the painted mint edge, never tint the serpent scales.
		float mint = max(0., min(gear.g, gear.b) - gear.r);
		if (right_hand && mint > .07 && gear.g > .47) {
			gear.rgb = vec3(gear.r + .72 * mint, gear.r, max(gear.b, gear.r + 1.16 * mint));
		}
		// Reject neighboring cells. Return to the original forearm after the hem.
		gear.a = smoothstep(.49, .85, gear.a) * step(.035,uv.y) * step(uv.x,.96);
		ink = mix(gear, ink, smoothstep(.47, .56, uv.y - uv.x));
	}
	ink.a = smoothstep(.10, .90, ink.a);
	return ink;
}

// One influence wins at each pixel. This keeps crossing fingers separate.
vec2 finger_uv(vec2 p) {
	float strongest = 0.;
	vec2 sample_at = p;
	for (int i = 0; i < joint_count; i++) {
		vec4 j = pivots[i];
		vec3 tip = tips[i];
		vec2 delta = tip.xy - j.xy;
		float span = length(delta);
		vec2 dir = delta / span;
		float along = dot(p - j.xy, dir);
		float across = dot(p - j.xy, vec2(-dir.y, dir.x));
		float radius = tip.z;
		float weight = smoothstep(-radius * .28, radius * .5, along) *
			(1. - smoothstep(radius * .66, radius * 1.5, length(vec2(across, max(0., along - span)))));
		if (hook && i == HOOK_INDEX) {
			float dy = p.y - tip.y;
			weight *= smoothstep(0., 4., HOOK_EDGE.x + dy * HOOK_EDGE.y - p.x) * (1. - smoothstep(8., 15., dy));
		}
		if (weight > strongest) {
			strongest = weight;
			vec2 local = unrotate(p, j.xy, rotations[i].xy);
			if (j.z > 0.) {
				float bend = dot(j.zw - j.xy, dir);
				float flex = smoothstep(bend - radius * .28, bend + radius * .32, along);
				local = mix(local, unrotate(local, j.zw, rotations[i].zw), flex);
			}
			sample_at = mix(p, local, weight);
		}
	}
	return sample_at;
}

bool cutout(vec2 p, int finger) {
	bool inside = false;
	vec2 a = OUTLINE[START[finger + 1] - 1];
	for (int i = START[finger]; i < START[finger + 1]; i++) {
		vec2 b = OUTLINE[i];
		if ((a.y > p.y) != (b.y > p.y)) {
			if (p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y)) {
				inside = !inside;
			}
		}
		a = b;
	}
	return inside;
}

void fragment() {
	vec2 size = 1. / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	if (right_hand) {
		p.x = size.x - p.x;
	}
	// Bend at the carpus while the sleeve keeps following the forearm.
	if (wrist_bend.z != 0.) {
		vec2 local = p - wrist_bend.xy;
		float radius = length(local);
		float forward = dot(local, vec2(.93, -.368)) / max(1., radius);
		float flex = wrist_bend.z * smoothstep(-.86, .485, forward) * smoothstep(0., 160., radius);
		p = unrotate(p, wrist_bend.xy, vec2(cos(flex), sin(flex)));
	}
	// Continue the painted forearm in bind space. A flexed thumb can
	// cross the extension line in screen space and must stay rigid.
	if (arm_extra > 0. && p.y > size.y * .80) {
		float dy = (p.y - size.y * .80) * arm_extra / (size.y * .14 + arm_extra);
		p += vec2(.57, -1.) * dy;
	}
	vec4 ink;
	if (opening && p.x > 580. && p.y < 690.) {
		vec4 fixed_ink = read_skin(texture(TEXTURE, skin_uv(p, size)), p, size);
		vec4 moving = vec4(0.);
		for (int i = 0; i < 4; i++) {
			vec2 origin = PALM[i];
			if (cutout(p, i) && distance(p, origin) > (i == 3 ? 35. : 41.)) {
				fixed_ink = vec4(0.);
			}
			vec2 q = unrotate(p, origin, rotations[i].xy);
			if (cutout(q, i)) {
				vec4 part = read_skin(texture(TEXTURE, skin_uv(q, size)), q, size);
				moving = vec4(part.rgb * part.a, part.a) + moving * (1. - part.a);
			}
		}
		ink = moving + vec4(fixed_ink.rgb * fixed_ink.a, fixed_ink.a) * (1. - moving.a);
		ink.rgb /= max(ink.a, .001);
	} else {
		vec2 q = finger_uv(p);
		ink = read_skin(texture(TEXTURE, skin_uv(q, size)), q, size);
	}
	COLOR = illuminate(ink);
	if (cast_light > .001) {
		vec2 d = (p - vec2(687., 498.)) / vec2(485., 440.);
		float reflected = max(0., 1. - dot(d, d) * .68);
		COLOR.rgb += cast_tint * cast_light * reflected * (.09 + ink.rgb * .29);
	}
	float stride = length(vec2(dFdx(sleeve_px.y), dFdy(sleeve_px.y)));
	if (sleeve_region.z > 0. && sleeve_shadow_strength > 0. && ink.a > .0) {
		float skin = wraps ? smoothstep(.47, .56, (p.y - p.x) / size.y) : 1.;
		COLOR.rgb *= 1. - skin * sleeve_shadow(stride);
	}
}
