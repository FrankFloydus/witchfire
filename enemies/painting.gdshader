shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://world/lighting/choir.gdshaderinc"

// Raw painted RGB and packed XY relief + cavity. The common output function
// converts the final display colour once, after lighting and distance haze.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_disable;
uniform bool cantor = false;
uniform float emission = 0.076;
instance uniform float flash = 0.0;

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
	pos.y += (0.5 - st.y) * span.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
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
	if (classic) {
		float luma = dot(col, vec3(0.27, 0.60, 0.13));
		col += 0.52 * (floor(luma * 18.0 + 0.5) / 18.0 - luma);
	}
	ALBEDO = choir_output(haze(col, CAMERA_POSITION_WORLD));
}
