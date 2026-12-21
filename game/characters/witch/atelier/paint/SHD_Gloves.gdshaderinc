// Fingerless cuts share the exact same local sample as the bare painting.
// Only the central swatch of the original Idle glove supplies ornament.
uniform sampler2D glove_cut : filter_linear, repeat_disable;
uniform vec4 glove_panel;
uniform vec3 glove_fabric;
uniform vec3 glove_thread;
uniform bool wraps = false;

vec3 fingerless(vec3 skin, vec2 p) {
	vec2 at = (p - vec2(90.,104.)) / 424.;
	if (min(at.x,at.y) < 0. || max(at.x,at.y) >= 1.) return skin;
	vec4 cut = textureLod(glove_cut, at, 0.);
	if (cut.a < .001) return skin;
	float value = dot(skin, vec3(.32,.44,.24));
	float relief = clamp((value - .24) * 2.45, .16, 1.64);
	vec3 cloth = glove_fabric * relief + vec3(.10,.08,.07) * smoothstep(.66,.93,value);
	vec2 axis = glove_panel.zw - glove_panel.xy;
	float span = length(axis);
	if (span > 1.) {
		vec2 up = axis / span;
		vec2 d = p - glove_panel.xy;
		vec2 local = vec2(dot(d,vec2(-up.y,up.x)), dot(d,up) - span * .5);
		local.y *= 184. / span;
		float fade = (1. - smoothstep(41.,59.,abs(local.x))) * (1. - smoothstep(70.,94.,abs(local.y)));
		if (fade > 0.) {
			vec2 uv = (vec2(249.,351.) + mat2(vec2(.816,.578), vec2(.578,-.816)) * local) / 627.;
			vec4 embroidery = textureLod(glove_art, uv, 0.);
			// Sample only the textile, dropping the old painting's colored rim.
			float rim = smoothstep(.01,.08, min(embroidery.g,embroidery.b) - embroidery.r);
			cloth = mix(cloth, embroidery.rgb * (.6 + .45 * relief), fade * embroidery.a * (1. - rim));
		}
	}
	vec3 binding = glove_fabric * .76 + vec3(.042,.028,.022);
	vec3 fabric = cloth * cut.r + relief * (binding * cut.g + glove_thread * cut.b);
	// Retain the original colored rim in the light.
	float edge = max(min(skin.g,skin.b) - skin.r, skin.b - max(skin.r,skin.g));
	return mix(skin, fabric, cut.a * (1. - smoothstep(.1,.27,edge)));
}
