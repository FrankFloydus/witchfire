shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://game/environments/catacombs/lighting/SHD_Lighting_Choir.gdshaderinc"

// Raw painted RGB and packed XY relief + cavity. The common output function
// converts the final display colour once, after lighting and distance haze.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_disable;
uniform bool cantor = false;
uniform float emission = 0.076;
instance uniform float flash = 0.0;
// Coverage, fracture, casting wrist and a small flex above the planted feet.
instance uniform vec4 frost = vec4(0.0);
instance uniform vec2 frost_origin = vec2(0.5);

varying vec3 facing;
varying vec2 st;
varying flat vec2 span;
varying flat vec4 region;

void vertex() {
	// Face the eye about Y even for actors near the edge of the screen.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 delta = CAMERA_POSITION_WORLD - center;
	facing = dot(delta.xz, delta.xz) > 0.000001 ? normalize(vec3(delta.x, 0.0, delta.z)) : vec3(0.0, 0.0, 1.0);
	vec3 right = vec3(facing.z, 0.0, -facing.x);
	span = abs(VERTEX.xy) * 2.0 * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	st = step(vec2(0.0), vec2(VERTEX.x, -VERTEX.y));
	vec2 cell = round(UV * vec2(4.0, 2.0) - st);
	region = vec4(cell, 1.0, 1.0) / vec4(4.0, 2.0, 4.0, 2.0);
	if (cantor) {
		// Native crop coordinates also apply to both 256-pixel cell variants.
		float x = floor(cell.x * 443.5 + 0.5);
		region = vec4(x + 2.0, cell.y * 444.0, 439.0, 440.0 + cell.y * 3.0) / vec4(1774.0, 887.0, 1774.0, 887.0);
	}
	pos = center + right * (st.x - 0.5) * span.x;
	pos += right * frost.w * (1.0 - st.y);
	pos.y += (0.5 - st.y) * span.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}

// Uneven planes divide the coat into chipped plates. The distance between
// the two nearest centres picks out fault lines as the actor breaks free.
vec2 ice_plates(vec2 p) {
	vec2 cell = floor(p);
	vec2 q = fract(p);
	vec2 nearest = vec2(9.0);
	float value = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 off = vec2(float(x), float(y));
			vec3 hash = fract((cell + off).xyx * vec3(.1031, .11369, .13787));
			hash += dot(hash, hash.yzx + 33.33);
			vec2 jitter = fract((hash.xx + hash.yz) * hash.zy);
			vec2 d = off + .13 + .74 * jitter - q;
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

vec3 frost_paint(vec3 col, vec2 uv, vec2 xy, float mip) {
	vec2 p = vec2(st.x + .37 * st.y, st.y - .24 * st.x);
	// Splits fork at the relief and kink twice before crossing a whole plate.
	vec2 splinter = abs(fract((p.yx + p * vec2(.37, -.27)) * vec2(29., 23.)) - .5) - .25;
	vec2 ripple = sin(p.yx * 85. + splinter * 3.2);
	vec2 plate = ice_plates(p * vec2(9., 7.) + .24 * splinter + .04 * ripple + .046 * xy);
	float edge = distance(st, frost_origin) + .13 * (plate.x - .5) + .025 * xy.y;
	float radius = frost.x * 1.24;
	float cover = smoothstep(0., .1, radius - edge);
	float front = 1. - smoothstep(.02, .10, abs(radius - edge - .05));
	vec2 delta = region.zw * .009;
	float rim = min(textureLod(atlas, uv - vec2(delta.x, 0.), mip).a,
					textureLod(atlas, uv + vec2(delta.x, 0.), mip).a);
	rim = min(rim, textureLod(atlas, uv - vec2(0., delta.y), mip).a);
	rim = 1. - smoothstep(.25, .79, rim);
	float light = dot(col, vec3(.36, .51, .13));
	vec3 vein = mix(vec3(.08, .96, .65), vec3(.73, .37, 1.), frost.z);
	vec3 ice = mix(vec3(.025, .09, .24), vec3(.52, .87, 1.),
			clamp(.04 + 1.3 * light + .25 * plate.x + .16 * xy.y, .0, 1.));
	ice += .45 * vec3(.65, .92, 1.) * smoothstep(.27, .61, light);
	ice += (.23 * vein + vec3(.46, .52, .58)) * rim;
	float seam = 1. - smoothstep(.012, .042 + .06 * frost.y, plate.y);
	ice += (.18 + .78 * frost.y) * seam * mix(vein, vec3(1.), .39);
	return mix(col, mix(col, ice, .9) + front * vein * .55, cover);
}

// Three.js uses a nearest magnifier and a trilinear minifier. Point mode
// explicitly reads the original level, including on distant actors.
vec4 sample_sheet(sampler2D sheet, vec2 uv, float mip) {
	ivec2 dims = textureSize(sheet, 0);
	vec2 dx = dFdx(st) * region.zw;
	vec2 dy = dFdy(st) * region.zw;
	float footprint = max(length(dx * vec2(dims)), length(dy * vec2(dims)));
	if (use_point || (classic ? mip == 0.0 : footprint <= 1.0)) {
		return texelFetch(sheet, clamp(ivec2(uv * vec2(dims)), ivec2(0), dims - ivec2(1)), 0);
	}
	if (classic) {
		return textureLod(sheet, uv, mip);
	}
	// The masonry uses nearest mip levels project-wide. Painted sheets
	// interpolate between their two levels even with that setting enabled.
	float lod = log2(footprint);
	float level = floor(lod);
	return mix(textureLod(sheet, uv, level), textureLod(sheet, uv, level + 1.0), fract(lod));
}

void fragment() {
	vec2 blocks = max(vec2(1.0), floor(span * 112.0 + 0.5));
	vec2 uv = region.xy + (classic ? (floor(st * blocks) + 0.5) / blocks : st) * region.zw;
	vec2 footprint = max(fwidth(st), 1.0 / blocks) * vec2(textureSize(atlas, 0)) * region.zw;
	float mip = max(0.0, floor(log2(max(footprint.x, footprint.y)) + 0.18));
	vec4 a = sample_sheet(atlas, uv, mip);
	vec3 b = sample_sheet(detail, uv, max(0.0, mip - 1.0)).rgb;
	if (a.a < 0.36) {
		discard;
	}
	vec2 xy = b.rg * 2.0 - 1.0;
	vec3 n = normalize(facing * sqrt(max(0.0, 1.0 - dot(xy, xy))) +
		vec3(facing.z, 0.0, -facing.x) * xy.x + vec3(0.0, xy.y, 0.0));
	vec3 col = illuminate(a.rgb * b.b, n, 0.038, 20.0, 1.0, CAMERA_POSITION_WORLD);
	col += a.rgb * vec3(0.42, 0.43, 0.48);
	col += smoothstep(0.59, 0.87, a.g) * max(a.b - a.r, 0.0) * vec3(0.13, 1.4, 1.0);
	col = min(col, vec3(0.62)) + (1.0 - exp(-max(col - 0.62, vec3(0.0)) * 2.35)) * 0.38;
	col += flash * vec3(0.97, 0.71, 0.65) * (0.3 + 0.7 * a.rgb) + emission * a.rgb;
	if (frost.x > 0.0) {
		col = frost_paint(col, uv, xy, mip);
	}
	if (classic) {
		float luma = dot(col, vec3(0.27, 0.60, 0.13));
		col += 0.52 * (floor(luma * 18.0 + 0.5) / 18.0 - luma);
	}
	ALBEDO = choir_output(haze(col, CAMERA_POSITION_WORLD));
}
