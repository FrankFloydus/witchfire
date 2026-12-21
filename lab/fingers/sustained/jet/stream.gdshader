shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D flame_sheet : filter_linear, repeat_disable;
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
uniform vec3 cold = vec3(.018, .85, .39);
uniform vec3 hot = vec3(.23, 1., .49);
uniform vec3 glint = vec3(.48, .67, .56);
uniform float spread : hint_range(.15, .8) = .48;
uniform float speed : hint_range(.2, 2.) = 1.;
uniform float intensity : hint_range(.1, 2.) = 1.;
instance uniform float age = 0.;
instance uniform float pressure = 1.;
instance uniform float front = 1.;
instance uniform float cut = 0.;
varying vec2 point;

// The caster aims along local -Z. Distribute the painting uniformly along
// the projected flight path, retaining the actual depth at each endpoint.
// Most of a world-space texture would otherwise collapse into the reticle.
void vertex() {
	mat4 mvp = PROJECTION_MATRIX * MODELVIEW_MATRIX;
	vec4 source = mvp * vec4(0., 0., 0., 1.);
	vec4 target = mvp * vec4(0., 0., -1., 1.);
	vec3 a = source.xyz / max(.001, source.w);
	vec3 b = target.xyz / max(.001, target.w);
	vec2 aspect = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.);
	vec2 axis = (b.xy - a.xy) * aspect;
	float span = max(.001, length(axis));
	vec2 side = vec2(axis.y, -axis.x) / span;
	float width = clamp(span, .38, .68) * spread * mix(.65, 1., pressure);
	point = vec2(UV.x * 2. - 1., 1. - UV.y * 1.33);
	vec3 pos = mix(a, b, max(0., point.y));
	pos.xy += (side * point.x * width + axis * min(0., point.y)) / aspect;
	POSITION = vec4(pos, 1.);
}

// The same eight brush drawings as the painted fingertips. Fade the foot
// of each lick into the pressure core before it rolls out to either side.
float lick(vec2 p, float tick) {
	float cell = mod(floor(tick), 8.);
	vec2 tile = vec2(mod(cell, 4.), floor(cell * .25));
	vec2 uv = vec2(.5 + p.x, .91 - .9 * p.y);
	vec4 ink = texture(flame_sheet, (tile + clamp(uv, .008, .992)) / vec2(4., 2.));
	float coverage = smoothstep(0., .13, p.y) * (1. - smoothstep(.91, 1., p.y));
	coverage *= 1. - smoothstep(.42, .5, abs(p.x));
	return ink.a * (.27 + .73 * ink.g) * coverage;
}

void fragment() {
	float t = age * speed;
	float s = point.y;
	float rise = smoothstep(-.025, .86, s);
	vec2 flow = vec2(point.x, s - 1.75 * t);
	float roll = texture(turbulence, flow * vec2(.24, .24) + vec2(.11 * t, 0.)).r - .5;
	float grain = texture(turbulence, flow * vec2(.72, .55) + vec2(.36 * roll, .24 * t)).r - .5;
	float curl = .48 * roll + .066 * grain + .064 * sin(flow.y * 13. + roll * 3.);
	float x = point.x + curl * (.26 + .74 * rise);
	float reach = s + .15 * curl;
	float width = .52 + 1.46 * rise;
	float stem = lick(vec2(x / width, (reach + .23) * .77), t * 19.);
	float high = lick(vec2((-x - .39 * s) / (.63 + .54 * rise), (reach - .04) * .99), t * 15. + 2.);
	float low = lick(vec2((x - .38 * s) / (.59 + .73 * rise), (reach - .26) * 1.22), t * 17. + 5.);
	float brush = max(.82 * stem, .86 * max(high, low)) + .12 * (high + low);
	float pressure_width = .108 + .11 * rise + .049 * roll;
	float fuel = exp(-abs(x) / pressure_width) * (1.09 - .29 * s);
	float fire = brush + fuel * (.92 + .55 * grain);
	float heat = floor(fire * 10. + .5) * .1;
	vec3 hue = mix(cold, hot, smoothstep(.38, .99, heat));
	vec3 color = hue * (.5 + .66 * heat) + glint * smoothstep(.84, 1.6, heat);
	float mist = exp(-2. * abs(x) / (.34 + .52 * rise)) * .48;
	float alpha = max(mist, smoothstep(.06, .52, fire));
	alpha *= smoothstep(-.305, -.06, reach - cut * 1.3);
	alpha *= 1. - smoothstep(front - .17, front + .07, reach);
	alpha *= 1. - smoothstep(.85, 1., s);
	alpha *= 1. - smoothstep(.78, .995, abs(point.x));
	alpha *= pressure * (1. - cut * cut);
	if (alpha < .005) discard;
	color *= intensity;
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color, vec3(2.2));
	ALPHA = alpha;
}
