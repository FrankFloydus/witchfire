// Paint the opaque surface inside the box. Never draw the box itself.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
instance uniform vec3 ink;
instance uniform float age;
varying flat mat4 to_local;

void vertex() {
	to_local = inverse(MODELVIEW_MATRIX);
}

void fragment() {
	float z = textureLod(depth, SCREEN_UV, 0.).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.);
	vec3 local = (to_local * view).xyz / view.w;
	if (abs(local.z) > .5) discard;
	vec2 p = local.xy * 2.;
	// Break up both the char and the embers with two hand-painted smoke curls.
	vec4 wash = texture(surge, (vec2(1.48,1.56) + p * .41) / vec2(4.,3.));
	vec4 grit = texture(surge, (vec2(2.5,1.5) + p.yx * .49) / vec2(4.,3.));
	float fleck = grit.g * grit.a;
	float soot = wash.g * wash.a;
	float r = length(p) + .36 * (.4 - soot) + .26 * (.3 - fleck);
	vec2 detail = p * 1.82 + .5;
	float dust = textureGrad(surge, (vec2(2.,1.) + fract(detail)) / vec2(4.,3.),
		dFdx(detail) / vec2(4.,3.), dFdy(detail) / vec2(4.,3.)).a;
	float stain = 1. - smoothstep(.33, .77, r + (.56 - dust) * .17);
	float cinder = smoothstep(.51, .75, fleck) * smoothstep(.25, .6, r);
	float glow = cinder * (1. - smoothstep(.2, 1.75, age));
	vec3 charred = vec3(.0019,.001,.002) * (.44 + .8 * soot);
	ALBEDO = charred + pow(ink, vec3(2.2)) * glow * .67;
	ALPHA = min(1., (.75 + .13 * dust) * stain + .22 * cinder) * (1. - smoothstep(.71,.99,length(p)))
		* (1. - smoothstep(.32,.5,abs(local.z))) * (1. - smoothstep(13.,16.,age));
}
