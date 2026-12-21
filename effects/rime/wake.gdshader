shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
uniform vec3 vein;
uniform float phase;
varying vec2 p;
varying float wake;

void vertex() {
	// Foreshorten the snow plume down the actual flight line. At point
	// blank range cap its size before it can cross the camera.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - center);
	vec3 axis = normalize(MODEL_MATRIX[2].xyz);
	vec3 tail = axis - eye * dot(eye, axis);
	wake = clamp(length(tail) * 3.25, .001, 1.22);
	vec3 along = wake > .001 ? normalize(tail) : INV_VIEW_MATRIX[0].xyz;
	vec3 across = normalize(cross(along, eye));
	p = (UV - .5) * vec2(.76 + wake, .76) + vec2(.5 * wake, .0);
	vec3 offset = (along * p.x + across * p.y) * min(.44 + 5.5 * phase, min(1., distance(center, CAMERA_POSITION_WORLD)));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center + offset, 1.);
}

void fragment() {
	vec2 q = vec2((p.x + .01) / (wake + .24), .52 + 1.94 * p.y);
	float taper = smoothstep(.16, .42, q.x) * (1. - smoothstep(.59, .98, q.x));
	float feather = 1. - smoothstep(.0, .46, abs(q.y - .5));
	if (taper * feather < .001) discard;
	vec2 drift = vec2(.09 * sin(phase * 9.), .11 * cos(phase * 17.));
	vec4 fog = texture(surge, (vec2(0.,1.) + clamp(q + drift,.01,.99)) / vec2(4.,3.));
	vec4 dust = texture(surge, (vec2(2.,2.) + clamp(vec2(q.x,1.-q.y) - drift,.01,.99)) / vec2(4.,3.));
	float powder = fog.g * fog.a + dust.g * dust.a;
	vec3 col = mix(vec3(.51,.68,.85), vein, .19) + .14 * powder;
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
	ALPHA = clamp(powder * taper * feather * .68, .0, .58);
}
