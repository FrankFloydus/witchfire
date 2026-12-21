shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform vec3 cold = vec3(.44, .033, .98);
uniform vec3 hot = vec3(.81, .106, 1.);
uniform vec3 glint = vec3(.83, .74, 1.);
uniform float lift : hint_range(0., 1.) = .54;
uniform float collapse : hint_range(0., 1.) = 0.;
uniform float radius : hint_range(.3, 1.4) = .92;
uniform float width : hint_range(.035, .24) = .145;
instance uniform float winding = 1.;
varying float facing;

// Two loose wraps close in opposite directions. The rear arcs pass behind
// the opaque pixels of the painted target, using its same upright billboard.
vec3 wrap(float u) {
	float close = smoothstep(.71, 1., lift);
	float p = lift + collapse * .13;
	float k = winding;
	float a = (u - .5) * 6.8 + .21 * k + .58 * sin(p * 5.7 + k * .94);
	float wave = sin(12. * u - 5.4 * p + k) + .42 * sin(29. * u + 9. * p);
	float r = radius * (1.14 - .22 * smoothstep(0., .62, p) + .05 * wave);
	float height = (u - .5) * 1.42 - .06 + .125 * k - .088 * cos(a);
	height += .082 * wave + .12 * (lift - 1.);
	vec3 cord = vec3(k * r * sin(a), height, cos(a) * .28);
	return cord * (1. - .49 * close) * (1. - .975 * collapse);
}

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 view = CAMERA_POSITION_WORLD - center;
	vec3 front = normalize(vec3(view.x, 0., view.z) + vec3(0., 0., .0001));
	vec3 right = vec3(front.z, 0., -front.x);
	float u = UV.x;
	vec3 at = wrap(u);
	vec2 along = normalize(wrap(u + .002).xy - wrap(u - .002).xy);
	float taper = smoothstep(0., .12, min(u, 1. - u));
	at.xy += vec2(-along.y, along.x) * (UV.y * 2. - 1.) * width * taper * (1. - .95 * collapse);
	facing = smoothstep(-.23, .15, at.z);
	vec3 pos = center + right * at.x + vec3(0., at.y, 0.) + front * at.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.);
}

void fragment() {
	float u = UV.x;
	float p = lift + .13 * collapse;
	float w = winding;
	float x = UV.y * 2. - 1.;
	float wave = 39. * u - 18. * p + w;
	float warp = .082 * sin(wave) + .056 * sin(1.82 * wave - w * 4.);
	float d = abs(x + warp);
	float trace = abs(x - .51 * sin(23. * u + 11. * p + w) - .17 * w);
	float spark = smoothstep(.15, .95, sin(27. * u - 31. * p + w * 2.));
	float glow = exp(-4.3 * d);
	float edge = 1. - smoothstep(.045, .18 + .082 * spark, d);
	float thread = 1. - smoothstep(.028, .14, trace);
	// Small tongues catching the moving cords reuse the Void flipbook.
	float cell = mod(floor(p * 12. + w + 2.), 8.);
	vec2 tile = vec2(mod(cell, 4.), floor(cell * .25));
	vec2 uv = vec2(.5 + .47 * x, .86 - .8 * fract(u * 3.2 - p * 1.3));
	vec4 ink = texture(sheet, (tile + uv) / vec2(4., 2.));
	float wisp = ink.a * (.19 + .81 * ink.g) * smoothstep(.1, .32, uv.y) * (1. - smoothstep(.67, .85, uv.y));
	vec3 color = cold * (glow * 1.4 + 1.13 * wisp) + hot * (.86 * thread + edge * .72);
	color += glint * edge * (.55 + .52 * spark);
	float alive = smoothstep(0., .115, lift) * (1. - collapse);
	float ends = smoothstep(.0, .13, min(u, 1. - u)) * (1. - smoothstep(.8, 1., abs(x)));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(min(color, vec3(1.8)), vec3(2.2));
	ALPHA = alive * ends * mix(.58, 1., facing);
}
